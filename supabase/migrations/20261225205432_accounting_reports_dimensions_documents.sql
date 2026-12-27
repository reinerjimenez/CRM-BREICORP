create table public.accounting_dimensions (
  id uuid primary key default gen_random_uuid(),
  taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
  code text not null,
  name text not null check (length(trim(name)) between 2 and 120),
  dimension_type text not null check (dimension_type in ('cost_center','project','area','line')),
  active boolean not null default true,
  unique (taxpayer_id, dimension_type, code)
);

create table public.accounting_dimension_values (
  id uuid primary key default gen_random_uuid(),
  dimension_id uuid not null references public.accounting_dimensions(id) on delete restrict,
  code text not null,
  name text not null check (length(trim(name)) between 2 and 120),
  active boolean not null default true,
  unique (dimension_id, code)
);

alter table public.accounting_journal_lines add column dimension_value_id uuid references public.accounting_dimension_values(id) on delete restrict;
create index accounting_journal_lines_dimension_idx on public.accounting_journal_lines(dimension_value_id) where dimension_value_id is not null;

create table public.accounting_source_documents (
  id uuid primary key default gen_random_uuid(),
  taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
  document_kind text not null check (document_kind in ('purchase','sale','payroll','inventory','provision','opening','adjustment')),
  document_type text not null,
  series text not null,
  number text not null,
  issue_date date not null,
  counterparty_name text not null check (length(trim(counterparty_name)) between 2 and 180),
  counterparty_tax_id text check (counterparty_tax_id is null or counterparty_tax_id ~ '^[0-9]{8,15}$'),
  currency_code text not null default 'PEN' check (currency_code ~ '^[A-Z]{3}$'),
  exchange_rate numeric(18,8) not null default 1 check (exchange_rate > 0),
  taxable_base numeric(18,2) not null default 0 check (taxable_base >= 0),
  tax_amount numeric(18,2) not null default 0 check (tax_amount >= 0),
  total_amount numeric(18,2) not null check (total_amount > 0),
  payment_condition text not null default 'unclassified' check (payment_condition in ('cash','credit','unclassified')),
  status text not null default 'received' check (status in ('received','in_review','accepted','observed')),
  observation text,
  journal_entry_id uuid references public.accounting_journal_entries(id) on delete restrict,
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique (taxpayer_id, document_type, series, number),
  check (total_amount = round((taxable_base + tax_amount) * exchange_rate, 2)),
  check ((status = 'observed') = (observation is not null))
);
create index accounting_source_documents_date_idx on public.accounting_source_documents(taxpayer_id, issue_date desc);

create table public.accounting_reconciliations (
  id uuid primary key default gen_random_uuid(),
  taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
  movement_id uuid not null references public.financial_movements(id) on delete restrict,
  journal_entry_id uuid not null references public.accounting_journal_entries(id) on delete restrict,
  statement_reference text not null check (length(trim(statement_reference)) between 2 and 180),
  statement_date date not null,
  amount numeric(18,2) not null check (amount <> 0),
  matched_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique (taxpayer_id, movement_id),
  unique (taxpayer_id, statement_reference)
);

create table public.accounting_provisions (
  id uuid primary key default gen_random_uuid(),
  taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
  period_id uuid not null references public.accounting_periods(id) on delete restrict,
  description text not null check (length(trim(description)) between 2 and 180),
  amount numeric(18,2) not null check (amount > 0),
  due_date date,
  expense_account_id uuid not null references public.accounting_accounts(id) on delete restrict,
  liability_account_id uuid not null references public.accounting_accounts(id) on delete restrict,
  journal_entry_id uuid not null unique references public.accounting_journal_entries(id) on delete restrict,
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now()
);

create function public.prepare_accounting_journal(p_taxpayer uuid, p_period uuid, p_entry_date date, p_memo text, p_source_type text, p_source_id text, p_idempotency_key uuid, p_lines jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; period public.accounting_periods%rowtype;
  chart uuid; entry uuid; line jsonb; line_account uuid; line_dimension uuid;
  line_debit numeric; line_credit numeric; debits numeric := 0; credits numeric := 0;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into t from public.accounting_taxpayers where id = p_taxpayer and active;
  if not found or not public.has_permission('accounting.write', t.company_id, t.taxpayer_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  if p_source_type not in ('opening_balance','purchase','sale','payroll','inventory','provision','adjustment') or nullif(trim(p_source_id),'') is null or p_lines is null or jsonb_typeof(p_lines) <> 'array' or jsonb_array_length(p_lines) < 2 or length(trim(p_memo)) not between 2 and 240 then raise exception 'invalid journal' using errcode = '22023'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_taxpayer::text || ':' || p_source_type || ':' || p_source_id, 0));
  select id into entry from public.accounting_journal_entries where taxpayer_id = t.id and source_type = p_source_type and source_id = p_source_id;
  if entry is not null then return entry; end if;
  select * into period from public.accounting_periods where id = p_period and taxpayer_id = t.id for update;
  if not found or period.status <> 'open' or p_entry_date not between period.starts_on and period.ends_on then raise exception 'period closed or date outside period' using errcode = '22023'; end if;
  select id into chart from public.accounting_chart_versions where taxpayer_id = t.id and status = 'active' and p_entry_date between valid_from and coalesce(valid_until,'infinity'::date) order by valid_from desc limit 1;
  if chart is null then raise exception 'active chart missing' using errcode = '23503'; end if;
  insert into public.accounting_journal_entries(taxpayer_id,period_id,entry_date,memo,status,source_type,source_id,idempotency_key,created_by)
  values(t.id,period.id,p_entry_date,trim(p_memo),'draft',p_source_type,p_source_id,p_idempotency_key,actor) returning id into entry;
  for line in select value from jsonb_array_elements(p_lines) loop
    line_account := (line->>'account_id')::uuid;
    line_debit := coalesce((line->>'debit')::numeric,0);
    line_credit := coalesce((line->>'credit')::numeric,0);
    line_dimension := nullif(line->>'dimension_value_id','')::uuid;
    if line_debit < 0 or line_credit < 0 or line_debit <> round(line_debit,2) or line_credit <> round(line_credit,2) or ((line_debit > 0) = (line_credit > 0)) then raise exception 'invalid journal line' using errcode = '22023'; end if;
    if not exists(select 1 from public.accounting_accounts where id=line_account and chart_version_id=chart and active and allows_posting) then raise exception 'account unavailable' using errcode = '23503'; end if;
    if line_dimension is not null and not exists(select 1 from public.accounting_dimension_values dv join public.accounting_dimensions d on d.id=dv.dimension_id where dv.id=line_dimension and dv.active and d.active and d.taxpayer_id=t.id) then raise exception 'dimension unavailable' using errcode = '23503'; end if;
    insert into public.accounting_journal_lines(journal_entry_id,account_id,description,debit,credit,dimension_value_id)
    values(entry,line_account,coalesce(nullif(trim(line->>'description'),''),trim(p_memo)),line_debit,line_credit,line_dimension);
    debits := debits + line_debit; credits := credits + line_credit;
  end loop;
  if debits <= 0 or debits <> credits then raise exception 'journal is not balanced' using errcode = '23514'; end if;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
  values(actor,'accounting.entry.prepared','journal_entry',entry::text,t.company_id,jsonb_build_object('taxpayer_id',t.taxpayer_id,'source_type',p_source_type,'source_id',p_source_id,'total',debits));
  return entry;
end;
$$;
revoke all on function public.prepare_accounting_journal(uuid,uuid,date,text,text,text,uuid,jsonb) from public, anon;
grant execute on function public.prepare_accounting_journal(uuid,uuid,date,text,text,text,uuid,jsonb) to authenticated;

create function public.post_accounting_draft(p_entry uuid)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := (select auth.uid()); e public.accounting_journal_entries%rowtype; t public.accounting_taxpayers%rowtype;
  period public.accounting_periods%rowtype; debits numeric(18,2); credits numeric(18,2); dep numeric(18,2); asset_row public.accounting_fixed_assets%rowtype;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into e from public.accounting_journal_entries where id=p_entry for update;
  if not found then raise exception 'entry unavailable' using errcode = '23503'; end if;
  select * into t from public.accounting_taxpayers where id=e.taxpayer_id and active;
  if not found or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  if e.status <> 'draft' then raise exception 'entry is not draft' using errcode = '22023'; end if;
  select * into period from public.accounting_periods where id=e.period_id for update;
  if period.status <> 'open' then raise exception 'period closed' using errcode = '22023'; end if;
  select coalesce(sum(debit),0),coalesce(sum(credit),0) into debits,credits from public.accounting_journal_lines where journal_entry_id=e.id;
  if debits <= 0 or debits <> credits then raise exception 'journal is not balanced' using errcode = '23514'; end if;
  if e.source_type = 'fixed_asset_depreciation' then
    select * into asset_row from public.accounting_fixed_assets where id=split_part(e.source_id,':',1)::uuid for update;
    select coalesce(sum(debit),0) into dep from public.accounting_journal_lines where journal_entry_id=e.id;
    update public.accounting_fixed_assets set accumulated_depreciation=accumulated_depreciation+dep where id=asset_row.id and accumulated_depreciation+dep<=cost-residual_value;
    if not found then raise exception 'asset depreciation exceeds depreciable value' using errcode = '22003'; end if;
  end if;
  update public.accounting_journal_entries set status='posted',posted_at=now() where id=e.id;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
  values(actor,'accounting.entry.posted','journal_entry',e.id::text,t.company_id,jsonb_build_object('taxpayer_id',t.taxpayer_id,'total',debits));
  return e.id;
end;
$$;
revoke all on function public.post_accounting_draft(uuid) from public, anon;
grant execute on function public.post_accounting_draft(uuid) to authenticated;

create function public.reverse_accounting_entry(p_entry uuid,p_period uuid,p_entry_date date,p_idempotency_key uuid,p_reason text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare actor uuid := (select auth.uid()); original public.accounting_journal_entries%rowtype; t public.accounting_taxpayers%rowtype;
  period public.accounting_periods%rowtype; reversal uuid; line record;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into original from public.accounting_journal_entries where id=p_entry for update;
  if not found then raise exception 'entry unavailable' using errcode = '23503'; end if;
  select * into t from public.accounting_taxpayers where id=original.taxpayer_id and active;
  if not found or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  if original.status <> 'posted' or original.source_type in ('reversal', 'fixed_asset_depreciation')
    or p_reason is null or length(trim(p_reason)) not between 3 and 231 then raise exception 'entry cannot be reversed' using errcode = '22023'; end if;
  select * into period from public.accounting_periods where id=p_period and taxpayer_id=t.id for update;
  if not found or period.status <> 'open' or p_entry_date not between period.starts_on and period.ends_on then raise exception 'period closed or date outside period' using errcode = '22023'; end if;
  perform pg_advisory_xact_lock(hashtextextended(t.id::text || ':reversal:' || original.id::text,0));
  select id into reversal from public.accounting_journal_entries where taxpayer_id=t.id and source_type='reversal' and source_id=original.id::text;
  if reversal is not null then return reversal; end if;
  insert into public.accounting_journal_entries(taxpayer_id,period_id,entry_date,memo,status,source_type,source_id,idempotency_key,created_by,posted_at)
  values(t.id,period.id,p_entry_date,'Reverso: '||trim(p_reason),'posted','reversal',original.id::text,p_idempotency_key,actor,now()) returning id into reversal;
  for line in select * from public.accounting_journal_lines where journal_entry_id=original.id loop
    insert into public.accounting_journal_lines(journal_entry_id,account_id,description,debit,credit,dimension_value_id)
    values(reversal,line.account_id,left('Reverso · '||line.description,180),line.credit,line.debit,line.dimension_value_id);
  end loop;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
  values(actor,'accounting.entry.reversed','journal_entry',original.id::text,t.company_id,jsonb_build_object('reversal_entry_id',reversal,'reason',trim(p_reason),'taxpayer_id',t.taxpayer_id));
  return reversal;
end;
$$;
revoke all on function public.reverse_accounting_entry(uuid,uuid,date,uuid,text) from public, anon;
grant execute on function public.reverse_accounting_entry(uuid,uuid,date,uuid,text) to authenticated;

create function public.close_accounting_period(p_taxpayer uuid,p_period uuid,p_reason text)
returns void language plpgsql security definer set search_path = '' as $$
declare actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; period public.accounting_periods%rowtype;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into t from public.accounting_taxpayers where id=p_taxpayer and active;
  if not found or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into period from public.accounting_periods where id=p_period and taxpayer_id=t.id for update;
  if not found or period.status <> 'open' or length(trim(p_reason)) not between 3 and 240 then raise exception 'period cannot be closed' using errcode = '22023'; end if;
  if exists(select 1 from public.accounting_journal_entries where period_id=period.id and status='draft') then raise exception 'period has drafts' using errcode = '22023'; end if;
  update public.accounting_periods set status='closed',closed_at=now(),closed_by=actor where id=period.id;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
  values(actor,'accounting.period.closed','accounting_period',period.id::text,t.company_id,jsonb_build_object('taxpayer_id',t.taxpayer_id,'reason',trim(p_reason)));
end;
$$;
revoke all on function public.close_accounting_period(uuid,uuid,text) from public, anon;
grant execute on function public.close_accounting_period(uuid,uuid,text) to authenticated;

create view public.accounting_journal with (security_invoker=true) as
select e.id,e.taxpayer_id,e.period_id,e.entry_date,e.memo,e.status,e.source_type,e.source_id,e.posted_at,
       sum(l.debit) as total_debit,sum(l.credit) as total_credit,count(l.id)::integer as line_count
from public.accounting_journal_entries e join public.accounting_journal_lines l on l.journal_entry_id=e.id
group by e.id;

create view public.accounting_general_ledger with (security_invoker=true) as
select e.taxpayer_id,e.period_id,e.entry_date,e.id as journal_entry_id,e.memo,a.id as account_id,a.code as account_code,a.name as account_name,
       l.id as line_id,l.description,l.dimension_value_id,l.debit,l.credit,(l.debit-l.credit) as net_amount
from public.accounting_journal_entries e join public.accounting_journal_lines l on l.journal_entry_id=e.id
join public.accounting_accounts a on a.id=l.account_id where e.status='posted';

create view public.accounting_trial_balance with (security_invoker=true) as
select e.taxpayer_id,e.period_id,a.id as account_id,a.code,a.name,a.account_type,
       sum(l.debit) as debit,sum(l.credit) as credit,sum(l.debit-l.credit) as balance
from public.accounting_journal_entries e
join public.accounting_journal_lines l on l.journal_entry_id=e.id
join public.accounting_accounts a on a.id=l.account_id
where e.status='posted'
group by e.taxpayer_id,e.period_id,a.id,a.code,a.name,a.account_type;

create view public.accounting_financial_statement with (security_invoker=true) as
select taxpayer_id,period_id,account_type,
       sum(case when account_type in ('asset','expense') then balance else -balance end) as statement_amount
from public.accounting_trial_balance group by taxpayer_id,period_id,account_type;

alter table public.accounting_dimensions enable row level security;
alter table public.accounting_dimension_values enable row level security;
alter table public.accounting_source_documents enable row level security;
alter table public.accounting_reconciliations enable row level security;
alter table public.accounting_provisions enable row level security;
revoke all on public.accounting_dimensions,public.accounting_dimension_values,public.accounting_source_documents,public.accounting_reconciliations,public.accounting_provisions from anon,authenticated;
grant select on public.accounting_dimensions,public.accounting_dimension_values,public.accounting_source_documents,public.accounting_reconciliations,public.accounting_provisions to authenticated;
grant select on public.accounting_journal,public.accounting_general_ledger,public.accounting_trial_balance,public.accounting_financial_statement to authenticated;
create policy accounting_dimensions_read on public.accounting_dimensions for select to authenticated using(exists(select 1 from public.accounting_taxpayers t where t.id=accounting_dimensions.taxpayer_id and public.has_permission('accounting.read',t.company_id,t.taxpayer_id)));
create policy accounting_dimension_values_read on public.accounting_dimension_values for select to authenticated using(exists(select 1 from public.accounting_dimensions d join public.accounting_taxpayers t on t.id=d.taxpayer_id where d.id=accounting_dimension_values.dimension_id and public.has_permission('accounting.read',t.company_id,t.taxpayer_id)));
create policy accounting_source_documents_read on public.accounting_source_documents for select to authenticated using(exists(select 1 from public.accounting_taxpayers t where t.id=accounting_source_documents.taxpayer_id and public.has_permission('accounting.read',t.company_id,t.taxpayer_id)));
create policy accounting_reconciliations_read on public.accounting_reconciliations for select to authenticated using(exists(select 1 from public.accounting_taxpayers t where t.id=accounting_reconciliations.taxpayer_id and public.has_permission('accounting.read',t.company_id,t.taxpayer_id)));
create policy accounting_provisions_read on public.accounting_provisions for select to authenticated using(exists(select 1 from public.accounting_taxpayers t where t.id=accounting_provisions.taxpayer_id and public.has_permission('accounting.read',t.company_id,t.taxpayer_id)));

create function public.register_accounting_document(p_id uuid,p_taxpayer uuid,p_kind text,p_type text,p_series text,p_number text,p_issue_date date,p_counterparty text,p_counterparty_tax_id text,p_currency text,p_exchange_rate numeric,p_base numeric,p_tax numeric,p_total numeric,p_condition text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; result uuid;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into t from public.accounting_taxpayers where id=p_taxpayer and active;
  if not found or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  if p_kind not in ('purchase','sale','payroll','inventory','provision','opening','adjustment') or p_total <= 0 or p_base < 0 or p_tax < 0 or p_exchange_rate <= 0 or p_total <> round((p_base+p_tax)*p_exchange_rate,2) then raise exception 'invalid source document amounts' using errcode = '22023'; end if;
  insert into public.accounting_source_documents(id,taxpayer_id,document_kind,document_type,series,number,issue_date,counterparty_name,counterparty_tax_id,currency_code,exchange_rate,taxable_base,tax_amount,total_amount,payment_condition,created_by)
  values(p_id,t.id,p_kind,trim(p_type),trim(p_series),trim(p_number),p_issue_date,trim(p_counterparty),nullif(trim(p_counterparty_tax_id),''),p_currency,p_exchange_rate,p_base,p_tax,p_total,p_condition,actor)
  on conflict(taxpayer_id,document_type,series,number) do nothing returning id into result;
  if result is null then
    select id into result from public.accounting_source_documents where taxpayer_id=t.id and document_type=trim(p_type) and series=trim(p_series) and number=trim(p_number);
    if result is null or not exists(select 1 from public.accounting_source_documents where id=result and document_kind=p_kind and issue_date=p_issue_date and counterparty_name=trim(p_counterparty) and total_amount=p_total and currency_code=p_currency and exchange_rate=p_exchange_rate) then
      raise exception 'document duplicate conflict' using errcode = '23505';
    end if;
  end if;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
  values(actor,'accounting.document.received','accounting_source_document',result::text,t.company_id,jsonb_build_object('taxpayer_id',t.taxpayer_id,'kind',p_kind,'status','received'));
  return result;
end;
$$;
revoke all on function public.register_accounting_document(uuid,uuid,text,text,text,text,date,text,text,text,numeric,numeric,numeric,numeric,text) from public, anon;
grant execute on function public.register_accounting_document(uuid,uuid,text,text,text,text,date,text,text,text,numeric,numeric,numeric,numeric,text) to authenticated;

create function public.reconcile_accounting_movement(p_taxpayer uuid,p_movement uuid,p_entry uuid,p_reference text,p_date date,p_amount numeric)
returns uuid language plpgsql security definer set search_path = '' as $$
declare actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; m public.financial_movements%rowtype;
  e public.accounting_journal_entries%rowtype; result uuid; entry_amount numeric(18,2);
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into t from public.accounting_taxpayers where id=p_taxpayer and active;
  if not found or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into m from public.financial_movements where id=p_movement and company_id=t.company_id;
  select * into e from public.accounting_journal_entries where id=p_entry and taxpayer_id=t.id and status='posted';
  if not found or m.id is null or p_amount <> abs(m.amount_signed) then raise exception 'movement or amount mismatch' using errcode = '22023'; end if;
  select coalesce(sum(debit),0) into entry_amount from public.accounting_journal_lines where journal_entry_id=e.id;
  if entry_amount <> p_amount or length(trim(p_reference)) not between 2 and 180 then raise exception 'entry or reference mismatch' using errcode = '22023'; end if;
  insert into public.accounting_reconciliations(taxpayer_id,movement_id,journal_entry_id,statement_reference,statement_date,amount,matched_by)
  values(t.id,m.id,e.id,trim(p_reference),p_date,p_amount,actor) returning id into result;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
  values(actor,'accounting.movement.reconciled','accounting_reconciliation',result::text,t.company_id,jsonb_build_object('taxpayer_id',t.taxpayer_id,'movement_id',m.id,'journal_entry_id',e.id));
  return result;
end;
$$;
revoke all on function public.reconcile_accounting_movement(uuid,uuid,uuid,text,date,numeric) from public, anon;
grant execute on function public.reconcile_accounting_movement(uuid,uuid,uuid,text,date,numeric) to authenticated;

create function public.prepare_accounting_provision(p_id uuid,p_taxpayer uuid,p_period uuid,p_entry_date date,p_description text,p_amount numeric,p_due_date date,p_expense_account uuid,p_liability_account uuid,p_idempotency_key uuid)
returns uuid language plpgsql security definer set search_path = '' as $$
declare actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; entry uuid;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' then raise exception 'not authorized' using errcode = '42501'; end if;
  select * into t from public.accounting_taxpayers where id=p_taxpayer and active;
  if not found or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized' using errcode = '42501'; end if;
  if p_amount is null or p_amount <= 0 or p_amount <> round(p_amount,2) or length(trim(p_description)) not between 2 and 180 then raise exception 'invalid provision' using errcode = '22023'; end if;
  entry := public.prepare_accounting_journal(p_taxpayer,p_period,p_entry_date,trim(p_description),'provision',p_id::text,p_idempotency_key,
    jsonb_build_array(jsonb_build_object('account_id',p_expense_account,'description',trim(p_description),'debit',p_amount,'credit',0),
      jsonb_build_object('account_id',p_liability_account,'description',trim(p_description),'debit',0,'credit',p_amount)));
  insert into public.accounting_provisions(id,taxpayer_id,period_id,description,amount,due_date,expense_account_id,liability_account_id,journal_entry_id,created_by)
  values(p_id,p_taxpayer,p_period,trim(p_description),p_amount,p_due_date,p_expense_account,p_liability_account,entry,actor)
  on conflict(id) do nothing;
  return entry;
end;
$$;
revoke all on function public.prepare_accounting_provision(uuid,uuid,uuid,date,text,numeric,date,uuid,uuid,uuid) from public, anon;
grant execute on function public.prepare_accounting_provision(uuid,uuid,uuid,date,text,numeric,date,uuid,uuid,uuid) to authenticated;
