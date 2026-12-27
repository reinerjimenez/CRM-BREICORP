create table public.accounting_tax_workpapers (
  id uuid primary key default gen_random_uuid(), taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
  period_id uuid not null references public.accounting_periods(id) on delete restrict,
  rule_id uuid not null references public.accounting_tax_rule_versions(id) on delete restrict,
  base_amount numeric(18,2) not null check(base_amount >= 0), rate numeric(9,6) not null check(rate between 0 and 100),
  tax_amount numeric(18,2) not null check(tax_amount >= 0), journal_entry_ids uuid[] not null default '{}',
  rule_snapshot jsonb not null check(jsonb_typeof(rule_snapshot)='object'), created_by uuid not null references public.profiles(id), created_at timestamptz not null default now(),
  unique(taxpayer_id,period_id,rule_id,base_amount,created_by)
);
alter table public.accounting_tax_workpapers enable row level security;
revoke all on public.accounting_tax_workpapers from public,anon,authenticated;
grant select on public.accounting_tax_workpapers to authenticated;
create policy accounting_tax_workpapers_read on public.accounting_tax_workpapers for select to authenticated
 using(exists(select 1 from public.accounting_taxpayers t where t.id=accounting_tax_workpapers.taxpayer_id and public.has_permission('accounting.read',t.company_id,t.taxpayer_id)));

create function public.prepare_accounting_tax_workpaper(p_taxpayer uuid,p_period uuid,p_rule_code text,p_base numeric,p_journal_entries uuid[] default '{}')
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; p public.accounting_periods%rowtype; r public.accounting_tax_rule_versions%rowtype; rate_value numeric; result uuid;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
  select * into t from public.accounting_taxpayers where id=p_taxpayer and active;
  select * into p from public.accounting_periods where id=p_period and taxpayer_id=p_taxpayer;
  if not found or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized' using errcode='42501'; end if;
  if p.status <> 'open' or p_base is null or p_base < 0 then raise exception 'invalid workpaper scope or amount' using errcode='22023'; end if;
  select * into r from public.accounting_tax_rule_versions where taxpayer_id=p_taxpayer and rule_code=p_rule_code and status='approved'
    and valid_from <= p.ends_on and (valid_until is null or valid_until >= p.starts_on) for share;
  if not found or exists(select 1 from unnest(r.required_parameters) q(key) where not (r.parameters ? q.key))
    or not (r.parameters ? 'rate') then raise exception 'tax rules missing or incomplete' using errcode='22023'; end if;
  begin rate_value := (r.parameters->>'rate')::numeric; exception when others then raise exception 'tax rate invalid' using errcode='22023'; end;
  if rate_value not between 0 and 100 then raise exception 'tax rate invalid' using errcode='22023'; end if;
  if exists(select 1 from unnest(p_journal_entries) e(id) where not exists(select 1 from public.accounting_journal_entries j where j.id=e.id and j.taxpayer_id=p_taxpayer and j.period_id=p_period and j.status='posted')) then
    raise exception 'journal source invalid' using errcode='22023'; end if;
  insert into public.accounting_tax_workpapers(taxpayer_id,period_id,rule_id,base_amount,rate,tax_amount,journal_entry_ids,rule_snapshot,created_by)
    values(p_taxpayer,p_period,r.id,p_base,rate_value,round(p_base*rate_value/100,2),p_journal_entries,
      jsonb_build_object('code',r.rule_code,'name',r.rule_name,'source',r.source_reference,'parameters',r.parameters),actor) returning id into result;
  return result;
end;
$$;
revoke all on function public.prepare_accounting_tax_workpaper(uuid,uuid,text,numeric,uuid[]) from public,anon;
grant execute on function public.prepare_accounting_tax_workpaper(uuid,uuid,text,numeric,uuid[]) to authenticated;

create table public.accounting_tax_book_formats(
  id uuid primary key default gen_random_uuid(), book_code text not null, version text not null,
  source_reference text not null, approved boolean not null default false, unique(book_code,version),
  check(length(trim(book_code)) between 2 and 60), check(length(trim(version)) between 1 and 40), check(length(trim(source_reference)) between 3 and 240)
);
alter table public.accounting_tax_book_formats enable row level security;
revoke all on public.accounting_tax_book_formats from public,anon,authenticated;
grant select on public.accounting_tax_book_formats to authenticated;
create policy accounting_tax_book_formats_read on public.accounting_tax_book_formats for select to authenticated using(approved);

create table public.accounting_tax_book_exports(
  id uuid primary key default gen_random_uuid(), taxpayer_id uuid not null references public.accounting_taxpayers(id),
  period_id uuid not null references public.accounting_periods(id), format_id uuid not null references public.accounting_tax_book_formats(id),
  rows jsonb not null check(jsonb_typeof(rows)='array'), created_by uuid not null references public.profiles(id), created_at timestamptz not null default now()
);
alter table public.accounting_tax_book_exports enable row level security;
revoke all on public.accounting_tax_book_exports from public,anon,authenticated;
grant select on public.accounting_tax_book_exports to authenticated;
create policy accounting_tax_book_exports_read on public.accounting_tax_book_exports for select to authenticated
 using(exists(select 1 from public.accounting_taxpayers t where t.id=accounting_tax_book_exports.taxpayer_id and public.has_permission('accounting.read',t.company_id,t.taxpayer_id)));

create function public.prepare_accounting_tax_book(p_taxpayer uuid,p_period uuid,p_format uuid)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; p public.accounting_periods%rowtype; f public.accounting_tax_book_formats%rowtype; result uuid; payload jsonb;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
  select * into t from public.accounting_taxpayers where id=p_taxpayer and active;
  select * into p from public.accounting_periods where id=p_period and taxpayer_id=p_taxpayer;
  select * into f from public.accounting_tax_book_formats where id=p_format and approved;
  if t.id is null or p.id is null or f.id is null or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'invalid book scope or format' using errcode='42501'; end if;
  if p.status <> 'closed' then raise exception 'period must be closed' using errcode='22023'; end if;
  select coalesce(jsonb_agg(jsonb_build_object('date',entry_date,'entry_id',journal_entry_id,'memo',memo,'account',account_code,'name',account_name,'description',description,'debit',debit::text,'credit',credit::text) order by entry_date,account_code), '[]'::jsonb)
  into payload from public.accounting_general_ledger where taxpayer_id=p_taxpayer and period_id=p_period;
  insert into public.accounting_tax_book_exports(taxpayer_id,period_id,format_id,rows,created_by) values(p_taxpayer,p_period,p_format,payload,actor) returning id into result;
  return result;
end;
$$;
revoke all on function public.prepare_accounting_tax_book(uuid,uuid,uuid) from public,anon;
grant execute on function public.prepare_accounting_tax_book(uuid,uuid,uuid) to authenticated;
