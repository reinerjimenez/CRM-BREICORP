create table public.capital_tariff_versions (
  id uuid primary key default gen_random_uuid(),
  currency text not null default 'PEN' check (currency in ('PEN','USD')),
  minimum_principal numeric(18,2) not null check (minimum_principal > 0),
  maximum_principal numeric(18,2) not null check (maximum_principal >= minimum_principal),
  valid_from date not null,
  valid_until date,
  borrower_monthly_rate numeric(9,6) not null check (borrower_monthly_rate between 0 and 100),
  investor_monthly_rate numeric(9,6) not null check (investor_monthly_rate between 0 and 100),
  placement_fee_rate numeric(9,6) not null default 0 check (placement_fee_rate between 0 and 100),
  advisor_commission_rate numeric(9,6) not null default 0 check (advisor_commission_rate between 0 and 100),
  notary_fee numeric(18,2) not null default 0 check (notary_fee >= 0),
  late_fee_rate numeric(9,6) not null default 0 check (late_fee_rate between 0 and 100),
  prepayment_fee_rate numeric(9,6) not null default 0 check (prepayment_fee_rate between 0 and 100),
  extension_fee_rate numeric(9,6) not null default 0 check (extension_fee_rate between 0 and 100),
  status text not null default 'draft' check (status in ('draft','approved','retired')),
  created_by uuid not null references public.profiles(id),
  approved_by uuid references public.profiles(id),
  approved_at timestamptz,
  created_at timestamptz not null default now(),
  check (valid_until is null or valid_until >= valid_from),
  check ((status='approved') = (approved_by is not null and approved_at is not null))
);
create index capital_tariff_approved_lookup on public.capital_tariff_versions(currency,valid_from,minimum_principal,maximum_principal) where status='approved';
alter table public.capital_tariff_versions enable row level security;
revoke all on public.capital_tariff_versions from public,anon,authenticated;
grant select on public.capital_tariff_versions to authenticated;
create policy capital_tariff_read on public.capital_tariff_versions for select to authenticated
 using (status='approved' or public.has_permission('capital.manage'));

create table public.capital_simulations (
  id uuid primary key default gen_random_uuid(),
  tariff_version_id uuid not null references public.capital_tariff_versions(id) on delete restrict,
  principal numeric(18,2) not null check (principal > 0),
  currency text not null check (currency in ('PEN','USD')),
  advisor_present boolean not null,
  results jsonb not null check (jsonb_typeof(results)='object'),
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);
alter table public.capital_simulations enable row level security;
revoke all on public.capital_simulations from public,anon,authenticated;
grant select on public.capital_simulations to authenticated;
create policy capital_simulations_read on public.capital_simulations for select to authenticated
 using (public.has_permission('capital.read') or public.has_permission('capital.manage'));

create function public.create_capital_tariff(
 p_currency text,p_minimum numeric,p_maximum numeric,p_from date,p_until date,
 p_borrower_rate numeric,p_investor_rate numeric,p_placement_rate numeric,p_advisor_rate numeric,
 p_notary numeric,p_late_rate numeric,p_prepayment_rate numeric,p_extension_rate numeric
) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); result uuid;
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' or not public.has_permission('capital.manage') then raise exception 'not authorized' using errcode='42501'; end if;
 if p_currency not in ('PEN','USD') or p_minimum is null or p_maximum is null or p_minimum<=0 or p_maximum<p_minimum or p_from is null or (p_until is not null and p_until<p_from)
  or p_borrower_rate not between 0 and 100 or p_investor_rate not between 0 and 100 or p_placement_rate not between 0 and 100 or p_advisor_rate not between 0 and 100
  or p_notary<0 or p_late_rate not between 0 and 100 or p_prepayment_rate not between 0 and 100 or p_extension_rate not between 0 and 100 then raise exception 'invalid tariff values' using errcode='22023'; end if;
 insert into public.capital_tariff_versions(currency,minimum_principal,maximum_principal,valid_from,valid_until,borrower_monthly_rate,investor_monthly_rate,placement_fee_rate,advisor_commission_rate,notary_fee,late_fee_rate,prepayment_fee_rate,extension_fee_rate,created_by)
 values(p_currency,p_minimum,p_maximum,p_from,p_until,p_borrower_rate,p_investor_rate,p_placement_rate,p_advisor_rate,p_notary,p_late_rate,p_prepayment_rate,p_extension_rate,actor) returning id into result;
 insert into public.audit_events(actor_id,action,target_type,target_id,details) values(actor,'capital.tariff.created','capital_tariff',result::text,jsonb_build_object('currency',p_currency,'from',p_from,'until',p_until));
 return result;
end; $$;

create function public.approve_capital_tariff(p_tariff uuid) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); t public.capital_tariff_versions%rowtype;
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' or not public.has_permission('capital.manage') then raise exception 'not authorized' using errcode='42501'; end if;
 perform pg_advisory_xact_lock(hashtext('capital_tariff_approval'));
 select * into t from public.capital_tariff_versions where id=p_tariff for update;
 if t.id is null or t.status<>'draft' or t.created_by=actor then raise exception 'tariff requires independent approval' using errcode='42501'; end if;
 if exists(select 1 from public.capital_tariff_versions x where x.status='approved' and x.currency=t.currency
   and numrange(x.minimum_principal,x.maximum_principal,'[]') && numrange(t.minimum_principal,t.maximum_principal,'[]')
   and daterange(x.valid_from,coalesce(x.valid_until,'infinity'::date),'[]') && daterange(t.valid_from,coalesce(t.valid_until,'infinity'::date),'[]')) then
   raise exception 'tariff ranges overlap' using errcode='23P01';
 end if;
 update public.capital_tariff_versions set status='approved',approved_by=actor,approved_at=clock_timestamp() where id=t.id;
 insert into public.audit_events(actor_id,action,target_type,target_id,details) values(actor,'capital.tariff.approved','capital_tariff',t.id::text,jsonb_build_object('currency',t.currency,'from',t.valid_from,'until',t.valid_until));
end; $$;

create function public.simulate_capital_tariff(p_principal numeric,p_currency text,p_advisor_present boolean,p_as_of date default current_date)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); t public.capital_tariff_versions%rowtype; result uuid; payload jsonb; interest_value numeric; investor_value numeric; company_value numeric; placement_value numeric; advisor_value numeric;
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1') <> 'aal2' or not (public.has_permission('capital.read') or public.has_permission('capital.manage')) then raise exception 'not authorized' using errcode='42501'; end if;
 if p_principal is null or p_principal<=0 or p_currency not in ('PEN','USD') or p_as_of is null then raise exception 'invalid simulation request' using errcode='22023'; end if;
 select * into t from public.capital_tariff_versions where status='approved' and currency=p_currency and p_principal between minimum_principal and maximum_principal and p_as_of>=valid_from and (valid_until is null or p_as_of<=valid_until);
 if not found then raise exception 'approved tariff unavailable for amount and date' using errcode='P0002'; end if;
 interest_value:=round(p_principal*t.borrower_monthly_rate/100,2); investor_value:=round(p_principal*t.investor_monthly_rate/100,2);
 company_value:=interest_value-investor_value; placement_value:=round(p_principal*t.placement_fee_rate/100,2); advisor_value:=round(p_principal*t.advisor_commission_rate/100,2);
 payload:=jsonb_build_object('principal',p_principal,'currency',p_currency,'monthly_interest',interest_value,'investor_interest',investor_value,'company_interest',company_value,
  'placement_fee',placement_value,'advisor_commission',case when p_advisor_present then advisor_value else 0 end,'company_commission',case when p_advisor_present then 0 else advisor_value end,
  'notary_fee',t.notary_fee,'late_fee_rate',t.late_fee_rate,'prepayment_fee_rate',t.prepayment_fee_rate,'extension_fee_rate',t.extension_fee_rate,'tariff_valid_from',t.valid_from,'tariff_valid_until',t.valid_until);
 insert into public.capital_simulations(tariff_version_id,principal,currency,advisor_present,results,created_by) values(t.id,p_principal,p_currency,p_advisor_present,payload,actor) returning id into result;
 return result;
end; $$;

revoke all on function public.create_capital_tariff(text,numeric,numeric,date,date,numeric,numeric,numeric,numeric,numeric,numeric,numeric,numeric),public.approve_capital_tariff(uuid),public.simulate_capital_tariff(numeric,text,boolean,date) from public,anon;
grant execute on function public.create_capital_tariff(text,numeric,numeric,date,date,numeric,numeric,numeric,numeric,numeric,numeric,numeric,numeric),public.approve_capital_tariff(uuid),public.simulate_capital_tariff(numeric,text,boolean,date) to authenticated;
