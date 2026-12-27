-- Preserve the existing journal engine and route purchases and sales through document review.
alter function public.prepare_accounting_journal(uuid,uuid,date,text,text,text,uuid,jsonb)
  rename to prepare_accounting_journal_core;
revoke all on function public.prepare_accounting_journal_core(uuid,uuid,date,text,text,text,uuid,jsonb)
  from public, anon, authenticated;

create function public.prepare_accounting_journal(
  p_taxpayer uuid, p_period uuid, p_entry_date date, p_memo text,
  p_source_type text, p_source_id text, p_idempotency_key uuid, p_lines jsonb
) returns uuid language plpgsql security definer set search_path = '' as $$
begin
  if p_source_type in ('purchase','sale') then
    raise exception 'document review required' using errcode = '22023';
  end if;
  return public.prepare_accounting_journal_core(
    p_taxpayer, p_period, p_entry_date, p_memo, p_source_type, p_source_id, p_idempotency_key, p_lines
  );
end;
$$;

create function public.review_accounting_document(p_document uuid, p_status text, p_reason text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := (select auth.uid());
  doc record;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'') <> 'aal2' then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  select d.id, d.status, d.journal_entry_id, d.observation, t.company_id
    into doc from public.accounting_source_documents d
    join public.accounting_taxpayers t on t.id = d.taxpayer_id and t.active
    where d.id = p_document and public.has_permission('accounting.write', t.company_id, t.taxpayer_id)
    for update of d;
  if not found then raise exception 'not authorized' using errcode = '42501'; end if;

  if p_status is null or p_status not in ('in_review','accepted','observed')
    or (p_status = 'observed' and coalesce(length(trim(p_reason)),0) not between 3 and 240) then
    raise exception 'invalid review' using errcode = '22023';
  end if;
  if doc.status = p_status and (p_status <> 'observed' or doc.observation = trim(p_reason)) then return doc.id; end if;
  if doc.journal_entry_id is not null or not (
    (doc.status in ('received','observed') and p_status = 'in_review')
    or (doc.status = 'in_review' and p_status in ('accepted','observed'))
  ) then raise exception 'invalid review transition' using errcode = '22023'; end if;

  update public.accounting_source_documents
    set status = p_status, observation = case when p_status = 'observed' then trim(p_reason) end
    where id = doc.id;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
    values (actor,'accounting.document.reviewed','accounting_source_document',doc.id::text,doc.company_id,
            jsonb_build_object('previous',doc.status,'status',p_status));
  return doc.id;
end;
$$;

create function public.prepare_accounting_document_entry(
  p_document uuid, p_period uuid, p_base_account uuid, p_counterpart_account uuid, p_tax_account uuid, p_idempotency_key uuid
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := (select auth.uid());
  doc record;
  entry uuid;
  lines jsonb;
  memo text;
  purchase boolean;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'') <> 'aal2' then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  select d.*, t.company_id into doc
    from public.accounting_source_documents d
    join public.accounting_taxpayers t on t.id = d.taxpayer_id and t.active
    where d.id = p_document and public.has_permission('accounting.write',t.company_id,t.taxpayer_id)
    for update of d;
  if not found then raise exception 'not authorized' using errcode = '42501'; end if;
  if doc.status <> 'accepted' or doc.document_kind not in ('purchase','sale')
    or doc.currency_code <> 'PEN' or doc.exchange_rate <> 1 or doc.taxable_base <= 0
    or p_base_account is null or p_counterpart_account is null or p_base_account = p_counterpart_account
    or ((doc.tax_amount > 0) <> (p_tax_account is not null))
    or p_tax_account in (p_base_account, p_counterpart_account) then
    raise exception 'invalid document posting' using errcode = '22023';
  end if;
  if doc.journal_entry_id is not null then
    if not exists(select 1 from public.accounting_journal_entries e
       where e.id = doc.journal_entry_id and e.period_id = p_period)
      or not exists(select 1 from public.accounting_journal_lines l
        where l.journal_entry_id = doc.journal_entry_id and l.account_id = p_base_account
          and greatest(l.debit,l.credit) = doc.taxable_base and (l.debit > 0) = (doc.document_kind = 'purchase'))
      or not exists(select 1 from public.accounting_journal_lines l
        where l.journal_entry_id = doc.journal_entry_id and l.account_id = p_counterpart_account
          and greatest(l.debit,l.credit) = doc.total_amount and (l.credit > 0) = (doc.document_kind = 'purchase'))
      or (p_tax_account is not null and not exists(select 1 from public.accounting_journal_lines l
        where l.journal_entry_id = doc.journal_entry_id and l.account_id = p_tax_account
          and greatest(l.debit,l.credit) = doc.tax_amount and l.description = 'Tributo declarado')) then
      raise exception 'document posting conflict' using errcode = '23505';
    end if;
    return doc.journal_entry_id;
  end if;

  purchase := doc.document_kind = 'purchase';
  memo := concat(case when purchase then 'Compra' else 'Venta' end, ' ', doc.series, '-', doc.number);
  lines := jsonb_build_array(
    jsonb_build_object('account_id',p_base_account,'description','Base declarada',
      'debit',case when purchase then doc.taxable_base else 0 end,'credit',case when purchase then 0 else doc.taxable_base end),
    jsonb_build_object('account_id',p_counterpart_account,'description','Contrapartida del comprobante',
      'debit',case when purchase then 0 else doc.total_amount end,'credit',case when purchase then doc.total_amount else 0 end));
  if p_tax_account is not null then
    lines := lines || jsonb_build_array(jsonb_build_object('account_id',p_tax_account,'description','Tributo declarado',
      'debit',case when purchase then doc.tax_amount else 0 end,'credit',case when purchase then 0 else doc.tax_amount end));
  end if;
  entry := public.prepare_accounting_journal_core(doc.taxpayer_id,p_period,doc.issue_date,memo,doc.document_kind,
    doc.id::text,p_idempotency_key,lines);
  update public.accounting_source_documents set journal_entry_id=entry where id=doc.id;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
    values(actor,'accounting.document.linked','accounting_source_document',doc.id::text,doc.company_id,
      jsonb_build_object('entry_id',entry));
  return entry;
end;
$$;

create or replace function public.reconcile_accounting_movement(
  p_taxpayer uuid,p_movement uuid,p_entry uuid,p_reference text,p_date date,p_amount numeric
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := (select auth.uid());
  t public.accounting_taxpayers%rowtype;
  e public.accounting_journal_entries%rowtype;
  m public.financial_movements%rowtype;
  bank public.finance_statement_matches%rowtype;
  saved public.accounting_reconciliations%rowtype;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'') <> 'aal2' then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  select * into t from public.accounting_taxpayers where id=p_taxpayer and active and is_internal;
  if not found or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id)
    or not public.has_permission('finance.read',t.company_id) then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  select * into m from public.financial_movements where id=p_movement and company_id=t.company_id;
  if not found then raise exception 'invalid bank reconciliation' using errcode = '22023'; end if;
  perform 1 from public.finance_operations where id=m.operation_id for update;
  select * into e from public.accounting_journal_entries where id=p_entry and taxpayer_id=t.id
    and status='posted' and source_type='finance_operation' and source_id=m.operation_id::text;
  if not found then raise exception 'invalid bank reconciliation' using errcode = '22023'; end if;
  select * into bank from public.finance_statement_matches where movement_id=m.id and company_id=t.company_id;
  if not found or bank.statement_amount is distinct from m.amount_signed
    or p_amount is distinct from abs(bank.statement_amount)
    or p_date is distinct from bank.statement_date or trim(p_reference) is distinct from bank.statement_ref
    or exists(select 1 from public.finance_controls where operation_id=m.operation_id and kind='reversal')
    or exists(select 1 from public.accounting_journal_entries where taxpayer_id=t.id and source_type='reversal' and source_id=e.id::text)
    or (select sum(debit) from public.accounting_journal_lines where journal_entry_id=e.id) is distinct from p_amount then
    raise exception 'invalid bank reconciliation' using errcode = '22023';
  end if;

  insert into public.accounting_reconciliations(taxpayer_id,movement_id,journal_entry_id,statement_reference,statement_date,amount,matched_by)
    values(t.id,m.id,e.id,bank.statement_ref,bank.statement_date,p_amount,actor)
    on conflict(taxpayer_id,movement_id) do nothing returning * into saved;
  if not found then
    select * into saved from public.accounting_reconciliations where taxpayer_id=t.id and movement_id=m.id;
    if row(saved.journal_entry_id,saved.statement_reference,saved.statement_date,saved.amount)
      is distinct from row(e.id,bank.statement_ref,bank.statement_date,p_amount) then
      raise exception 'reconciliation conflict' using errcode = '23505';
    end if;
    return saved.id;
  end if;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
    values(actor,'accounting.movement.reconciled','accounting_reconciliation',saved.id::text,t.company_id,
      jsonb_build_object('movement_id',m.id,'journal_entry_id',e.id));
  return saved.id;
end;
$$;

create view public.accounting_bank_candidates with (security_invoker=true) as
select t.id taxpayer_id, e.period_id, e.id journal_entry_id, b.movement_id, b.statement_ref,
       b.statement_date, abs(b.statement_amount)::text amount, r.id reconciliation_id
from public.accounting_taxpayers t
join public.accounting_journal_entries e on e.taxpayer_id=t.id and e.source_type='finance_operation' and e.status='posted'
join public.financial_movements m on m.company_id=t.company_id and m.operation_id::text=e.source_id
join public.finance_statement_matches b on b.movement_id=m.id and b.company_id=t.company_id
left join public.accounting_reconciliations r on r.taxpayer_id=t.id and r.movement_id=m.id
where t.active and t.is_internal and not exists(
  select 1 from public.accounting_journal_entries x where x.taxpayer_id=t.id and x.source_type='reversal' and x.source_id=e.id::text
);
revoke all on public.accounting_bank_candidates from public, anon, authenticated;
grant select on public.accounting_bank_candidates to authenticated;

revoke all on function public.prepare_accounting_journal(uuid,uuid,date,text,text,text,uuid,jsonb),
  public.review_accounting_document(uuid,text,text), public.prepare_accounting_document_entry(uuid,uuid,uuid,uuid,uuid,uuid) from public, anon;
grant execute on function public.prepare_accounting_journal(uuid,uuid,date,text,text,text,uuid,jsonb),
  public.review_accounting_document(uuid,text,text), public.prepare_accounting_document_entry(uuid,uuid,uuid,uuid,uuid,uuid) to authenticated;
