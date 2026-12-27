create function public.save_accounting_tax_rule(p_taxpayer uuid, p_code text, p_name text,
  p_valid_from date, p_valid_until date, p_source text, p_parameters jsonb, p_required text[])
returns uuid language plpgsql security definer set search_path = '' as $$
declare actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; rule_id uuid;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'), 'aal1') <> 'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
  select * into t from public.accounting_taxpayers where id=p_taxpayer and active;
  if not found or not public.has_permission('accounting.write', t.company_id, t.taxpayer_id) then raise exception 'not authorized' using errcode='42501'; end if;
  if p_code !~ '^[a-z][a-z0-9_.-]{1,79}$' or length(trim(p_name)) not between 2 and 160
    or length(trim(p_source)) not between 3 and 240 or p_valid_until < p_valid_from
    or jsonb_typeof(p_parameters) <> 'object' or cardinality(p_required) > 50 then
    raise exception 'invalid tax rule' using errcode='22023';
  end if;
  if exists(select 1 from public.accounting_tax_rule_versions where taxpayer_id=p_taxpayer and rule_code=p_code
    and daterange(valid_from, coalesce(valid_until, 'infinity'::date), '[]') && daterange(p_valid_from, coalesce(p_valid_until, 'infinity'::date), '[]')) then
    raise exception 'overlapping tax rule version' using errcode='23P01';
  end if;
  insert into public.accounting_tax_rule_versions(taxpayer_id,rule_code,rule_name,valid_from,valid_until,source_reference,parameters,required_parameters,created_by)
    values(p_taxpayer,p_code,trim(p_name),p_valid_from,p_valid_until,trim(p_source),p_parameters,p_required,actor) returning id into rule_id;
  return rule_id;
end;
$$;

create function public.approve_accounting_tax_rule(p_rule uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare actor uuid := (select auth.uid()); r public.accounting_tax_rule_versions%rowtype; t public.accounting_taxpayers%rowtype;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'), 'aal1') <> 'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
  select * into r from public.accounting_tax_rule_versions where id=p_rule for update;
  select * into t from public.accounting_taxpayers where id=r.taxpayer_id and active;
  if r.id is null or not public.has_permission('identity.manage',t.company_id,t.taxpayer_id)
    or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) or actor=r.created_by then
    raise exception 'not authorized' using errcode='42501';
  end if;
  if r.status <> 'draft' or exists(select 1 from unnest(r.required_parameters) required(key) where not (r.parameters ? required.key)) then
    raise exception 'tax rule incomplete or already resolved' using errcode='22023';
  end if;
  update public.accounting_tax_rule_versions set status='approved',approved_by=actor,approved_at=clock_timestamp() where id=r.id;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
    values(actor,'accounting.tax_rule.approved','tax_rule',r.id::text,t.company_id,jsonb_build_object('rule_code',r.rule_code,'source',r.source_reference));
end;
$$;
revoke all on function public.save_accounting_tax_rule(uuid,text,text,date,date,text,jsonb,text[]) from public,anon;
revoke all on function public.approve_accounting_tax_rule(uuid) from public,anon;
grant execute on function public.save_accounting_tax_rule(uuid,text,text,date,date,text,jsonb,text[]) to authenticated;
grant execute on function public.approve_accounting_tax_rule(uuid) to authenticated;

create table public.accounting_tax_filings (
  id uuid primary key default gen_random_uuid(), taxpayer_id uuid not null references public.accounting_taxpayers(id) on delete restrict,
  period_id uuid not null references public.accounting_periods(id) on delete restrict,
  filing_code text not null check(length(trim(filing_code)) between 2 and 80),
  evidence_reference text not null check(length(trim(evidence_reference)) between 3 and 240),
  payment_reference text, filed_at timestamptz not null, paid_at timestamptz,
  created_by uuid not null references public.profiles(id) on delete restrict, created_at timestamptz not null default now(),
  unique(taxpayer_id,period_id,filing_code)
);
alter table public.accounting_tax_filings enable row level security;
revoke all on public.accounting_tax_filings from public,anon,authenticated;
grant select on public.accounting_tax_filings to authenticated;
create policy accounting_tax_filings_read on public.accounting_tax_filings for select to authenticated
  using(exists(select 1 from public.accounting_taxpayers t where t.id=accounting_tax_filings.taxpayer_id and public.has_permission('accounting.read',t.company_id,t.taxpayer_id)));

create function public.record_accounting_tax_filing(p_taxpayer uuid,p_period uuid,p_code text,p_evidence text,p_filed_at timestamptz,p_payment_reference text default null,p_paid_at timestamptz default null)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); t public.accounting_taxpayers%rowtype; filing_id uuid;
begin
  if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
  select * into t from public.accounting_taxpayers where id=p_taxpayer and active;
  if not found or not public.has_permission('accounting.write',t.company_id,t.taxpayer_id) then raise exception 'not authorized' using errcode='42501'; end if;
  if not exists(select 1 from public.accounting_periods where id=p_period and taxpayer_id=p_taxpayer)
    or length(trim(p_code)) not between 2 and 80 or length(trim(p_evidence)) not between 3 and 240 or p_filed_at is null
    or (p_paid_at is not null and p_payment_reference is null) then raise exception 'invalid filing evidence' using errcode='22023'; end if;
  insert into public.accounting_tax_filings(taxpayer_id,period_id,filing_code,evidence_reference,filed_at,payment_reference,paid_at,created_by)
    values(p_taxpayer,p_period,trim(p_code),trim(p_evidence),p_filed_at,nullif(trim(p_payment_reference),''),p_paid_at,actor)
    on conflict(taxpayer_id,period_id,filing_code) do nothing returning id into filing_id;
  if filing_id is null then
    select id into filing_id from public.accounting_tax_filings where taxpayer_id=p_taxpayer and period_id=p_period and filing_code=trim(p_code)
      and evidence_reference=trim(p_evidence) and filed_at=p_filed_at
      and payment_reference is not distinct from nullif(trim(p_payment_reference),'') and paid_at is not distinct from p_paid_at;
    if filing_id is null then raise exception 'filing evidence conflicts with existing record' using errcode='23505'; end if;
  end if;
  insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details)
    values(actor,'accounting.tax_filing.recorded','tax_filing',filing_id::text,t.company_id,jsonb_build_object('period_id',p_period,'filing_code',trim(p_code),'evidence_reference',trim(p_evidence)));
  return filing_id;
end;
$$;
revoke all on function public.record_accounting_tax_filing(uuid,uuid,text,text,timestamptz,text,timestamptz) from public,anon;
grant execute on function public.record_accounting_tax_filing(uuid,uuid,text,text,timestamptz,text,timestamptz) to authenticated;
