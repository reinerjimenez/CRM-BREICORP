create or replace function public.record_accounting_tax_filing(p_taxpayer uuid,p_period uuid,p_code text,p_evidence text,p_filed_at timestamptz,p_payment_reference text default null,p_paid_at timestamptz default null)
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
