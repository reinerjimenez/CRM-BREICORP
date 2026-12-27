alter table public.loan_cash_events add column borrower_fee numeric(18,2) not null default 0 check(borrower_fee>=0);

create table public.loan_schedule_extensions (
 id uuid primary key, schedule_id uuid not null references public.loan_schedule(id) on delete restrict,
 version integer not null check(version>0), prior_due_date date not null, requested_due_date date not null check(requested_due_date>prior_due_date),
 fee_rate numeric(9,6) not null check(fee_rate between 0 and 100), fee_amount numeric(18,2) not null check(fee_amount>=0),
 agreement_reference text not null check(length(trim(agreement_reference)) between 3 and 240),
 status text not null default 'pending' check(status in ('pending','approved','observed')),
 requested_by uuid not null references public.profiles(id), reviewed_by uuid references public.profiles(id), reviewed_at timestamptz, review_note text,
 created_at timestamptz not null default now(), unique(schedule_id,version),
 check((status='pending')=(reviewed_by is null and reviewed_at is null))
);
create unique index loan_one_pending_extension on public.loan_schedule_extensions(schedule_id) where status='pending';
create table public.loan_schedule_policy_charges (
 id uuid primary key default gen_random_uuid(), schedule_id uuid not null references public.loan_schedule(id) on delete restrict,
 kind text not null check(kind in ('late_fee','prepayment_fee','extension_fee')), policy_rate numeric(9,6) not null check(policy_rate between 0 and 100),
 fee_base numeric(18,2) not null check(fee_base>0), fee_amount numeric(18,2) not null check(fee_amount>0),
 extension_id uuid references public.loan_schedule_extensions(id) on delete restrict, source_event_key uuid, created_by uuid not null references public.profiles(id), created_at timestamptz not null default now(),
 check((kind='extension_fee')=(extension_id is not null))
);
create unique index loan_one_late_fee_per_schedule on public.loan_schedule_policy_charges(schedule_id) where kind='late_fee';
create unique index loan_one_fee_per_source_event on public.loan_schedule_policy_charges(source_event_key,kind) where source_event_key is not null;
create table public.loan_cash_event_policy_charges (
 event_id uuid not null references public.loan_cash_events(id) on delete restrict, charge_id uuid not null references public.loan_schedule_policy_charges(id) on delete restrict,
 created_at timestamptz not null default now(), primary key(event_id,charge_id)
);

alter table public.loan_schedule_extensions enable row level security;
alter table public.loan_schedule_policy_charges enable row level security;
alter table public.loan_cash_event_policy_charges enable row level security;
revoke all on public.loan_schedule_extensions,public.loan_schedule_policy_charges,public.loan_cash_event_policy_charges from public,anon,authenticated;
grant select on public.loan_schedule_extensions,public.loan_schedule_policy_charges,public.loan_cash_event_policy_charges to authenticated;
create policy loan_schedule_extensions_read on public.loan_schedule_extensions for select to authenticated using(exists(select 1 from public.loan_schedule s join public.loan_contracts c on c.id=s.contract_id join public.loan_applications a on a.id=c.application_id where s.id=schedule_id and (public.has_permission('capital.read',a.company_id) or public.has_permission('capital.manage'))));
create policy loan_schedule_policy_charges_read on public.loan_schedule_policy_charges for select to authenticated using(exists(select 1 from public.loan_schedule s join public.loan_contracts c on c.id=s.contract_id join public.loan_applications a on a.id=c.application_id where s.id=schedule_id and (public.has_permission('capital.read',a.company_id) or public.has_permission('capital.manage'))));
create policy loan_cash_event_policy_charges_read on public.loan_cash_event_policy_charges for select to authenticated using(exists(select 1 from public.loan_cash_events e where e.id=event_id and (public.has_permission('capital.read',e.company_id) or public.has_permission('capital.manage'))));

create function public.request_loan_schedule_extension(p_id uuid,p_schedule uuid,p_due_date date,p_reference text) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); s public.loan_schedule%rowtype; c public.loan_contracts%rowtype; app public.loan_applications%rowtype; prior_due date; rate numeric; amount_due numeric; result uuid; next_version integer;
begin
 select * into s from public.loan_schedule where id=p_schedule for update; select * into c from public.loan_contracts where id=s.contract_id; select * into app from public.loan_applications where id=c.application_id;
 if actor is null or s.id is null or c.status<>'active' or not public.has_permission('capital.manage',app.company_id) or not public.has_permission('finance.write',app.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 select coalesce(max(requested_due_date) filter(where status='approved'),s.due_date) into prior_due from public.loan_schedule_extensions where schedule_id=s.id;
 if p_id is null or p_due_date is null or p_due_date<=prior_due or length(trim(p_reference)) not between 3 and 240 then raise exception 'invalid schedule extension' using errcode='22023'; end if;
 rate:=coalesce((c.terms_snapshot->'results'->>'extension_fee_rate')::numeric,0);
 select coalesce(max(version),0)+1 into next_version from public.loan_schedule_extensions where schedule_id=s.id;
 select (pending_amount::numeric) into amount_due from public.finance_obligation_balances where id=(select obligation_id from public.loan_schedule_obligations where schedule_id=s.id);
 if coalesce(amount_due,0)<=0 then raise exception 'settled schedule cannot be extended' using errcode='22023'; end if;
 insert into public.loan_schedule_extensions(id,schedule_id,version,prior_due_date,requested_due_date,fee_rate,fee_amount,agreement_reference,requested_by)
 values(p_id,s.id,next_version,prior_due,p_due_date,rate,round(amount_due*rate/100,2),trim(p_reference),actor) returning id into result;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.loan_schedule_extension.requested','loan_schedule_extension',result::text,app.company_id,jsonb_build_object('schedule_id',s.id,'prior_due_date',prior_due,'requested_due_date',p_due_date,'fee_rate',rate));
 return result;
end; $$;

create function public.review_loan_schedule_extension(p_extension uuid,p_status text,p_note text default null) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); request public.loan_schedule_extensions%rowtype; s public.loan_schedule%rowtype; c public.loan_contracts%rowtype; app public.loan_applications%rowtype; obligation uuid;
begin
 select * into request from public.loan_schedule_extensions where id=p_extension for update; select * into s from public.loan_schedule where id=request.schedule_id for update; select * into c from public.loan_contracts where id=s.contract_id; select * into app from public.loan_applications where id=c.application_id;
 if actor is null or request.id is null or request.status<>'pending' or request.requested_by=actor or not public.has_permission('capital.manage',app.company_id) or not public.has_permission('finance.write',app.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'independent authorized review required' using errcode='42501'; end if;
 if p_status not in ('approved','observed') or (p_status='observed' and length(trim(coalesce(p_note,'')))<3) then raise exception 'invalid extension review' using errcode='22023'; end if;
 update public.loan_schedule_extensions set status=p_status,reviewed_by=actor,reviewed_at=clock_timestamp(),review_note=nullif(trim(p_note),'') where id=request.id;
 if p_status='approved' then
  select obligation_id into obligation from public.loan_schedule_obligations where schedule_id=s.id;
  update public.finance_obligations set due_date=request.requested_due_date,total_amount=total_amount+request.fee_amount where id=obligation;
  if request.fee_amount>0 then insert into public.loan_schedule_policy_charges(schedule_id,kind,policy_rate,fee_base,fee_amount,extension_id,created_by) values(s.id,'extension_fee',request.fee_rate,(request.fee_amount*100/nullif(request.fee_rate,0)),request.fee_amount,request.id,actor); end if;
 end if;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.loan_schedule_extension.'||p_status,'loan_schedule_extension',request.id::text,app.company_id,jsonb_build_object('schedule_id',s.id,'effective_due_date',request.requested_due_date,'fee_amount',request.fee_amount));
end; $$;

create function public.calculate_loan_policy_fee(p_contract uuid,p_schedule uuid,p_interest numeric,p_principal numeric,p_paid_on date,p_event uuid) returns numeric language plpgsql security definer set search_path='' as $$
declare c public.loan_contracts%rowtype; s public.loan_schedule%rowtype; fee numeric:=0; base numeric; rate numeric; prior_interest numeric; prior_principal numeric; effective_due date; pending_fee numeric;
begin
 select * into c from public.loan_contracts where id=p_contract; select * into s from public.loan_schedule where id=p_schedule;
 select coalesce(max(requested_due_date) filter(where status='approved'),s.due_date) into effective_due from public.loan_schedule_extensions where schedule_id=s.id;
 if p_paid_on>effective_due and not exists(select 1 from public.loan_schedule_policy_charges where schedule_id=s.id and kind='late_fee') then
  rate:=coalesce((c.terms_snapshot->'results'->>'late_fee_rate')::numeric,0);
  select coalesce(sum(borrower_interest),0),coalesce(sum(principal_amount),0) into prior_interest,prior_principal from public.loan_cash_events where schedule_id=s.id and event_type='borrower_collection' and reversed_at is null;
  base:=greatest(s.borrower_interest-prior_interest,0)+greatest(s.principal_due-prior_principal,0);
  if rate>0 and base>0 then fee:=round(base*rate/100,2); if fee>0 then insert into public.loan_schedule_policy_charges(schedule_id,kind,policy_rate,fee_base,fee_amount,source_event_key,created_by) values(s.id,'late_fee',rate,base,fee,p_event,(select auth.uid())); update public.finance_obligations set total_amount=total_amount+fee where id=(select obligation_id from public.loan_schedule_obligations where schedule_id=s.id); end if; end if;
 end if;
 if p_principal>0 and p_paid_on<effective_due then
  rate:=coalesce((c.terms_snapshot->'results'->>'prepayment_fee_rate')::numeric,0); base:=p_principal;
  if rate>0 then pending_fee:=round(base*rate/100,2); if pending_fee>0 then fee:=fee+pending_fee; insert into public.loan_schedule_policy_charges(schedule_id,kind,policy_rate,fee_base,fee_amount,source_event_key,created_by) values(s.id,'prepayment_fee',rate,base,pending_fee,p_event,(select auth.uid())); update public.finance_obligations set total_amount=total_amount+pending_fee where id=(select obligation_id from public.loan_schedule_obligations where schedule_id=s.id); end if; end if;
 end if;
 select coalesce(sum(ch.fee_amount),0) into fee from public.loan_schedule_policy_charges ch where ch.schedule_id=s.id and not exists(select 1 from public.loan_cash_event_policy_charges l join public.loan_cash_events e on e.id=l.event_id where l.charge_id=ch.id and e.reversed_at is null);
 return fee;
end; $$;

do $$
declare definition text; original text; updated text;
begin
 select pg_get_functiondef('public.record_loan_cash_event(uuid,uuid,uuid,text,uuid,uuid,uuid,numeric,numeric,numeric,text,timestamptz)'::regprocedure) into definition;
 original:='right_principal numeric;'; updated:='right_principal numeric; fee numeric;';
 if position(original in definition)=0 then raise exception 'loan cash event declaration not found'; end if; definition:=replace(definition,original,updated);
 original:='case when p_event_type=''borrower_collection'' then p_interest+p_principal else p_amount end'; updated:='case when p_event_type=''borrower_collection'' then p_interest+p_principal+coalesce(saved.borrower_fee,0) else p_amount end';
 if position(original in definition)=0 then raise exception 'loan cash event idempotency check not found'; end if; definition:=replace(definition,original,updated);
 original:='company_right:=p_interest-investor_right; total:=p_interest+p_principal;'; updated:='company_right:=p_interest-investor_right; fee:=public.calculate_loan_policy_fee(p_contract,p_schedule,p_interest,p_principal,p_occurred_at::date,p_id); company_right:=company_right+fee; total:=p_interest+p_principal+fee;';
 if position(original in definition)=0 then raise exception 'loan cash event policy calculation point not found'; end if; definition:=replace(definition,original,updated);
 original:='investor_interest,company_interest,cash_account_id,category_id,finance_operation_id'; updated:='investor_interest,company_interest,borrower_fee,cash_account_id,category_id,finance_operation_id';
 if position(original in definition)=0 then raise exception 'loan cash event columns not found'; end if; definition:=replace(definition,original,updated);
 original:='case when p_event_type=''borrower_collection'' then company_right else 0 end,p_account,p_category,op'; updated:='case when p_event_type=''borrower_collection'' then company_right else 0 end,case when p_event_type=''borrower_collection'' then fee else 0 end,p_account,p_category,op';
 if position(original in definition)=0 then raise exception 'loan cash event fee value point not found'; end if; definition:=replace(definition,original,updated);
 original:='perform public.allocate_obligation(obligation,op,p_interest+p_principal);'; updated:='perform public.allocate_obligation(obligation,op,p_interest+p_principal+fee); insert into public.loan_cash_event_policy_charges(event_id,charge_id) select p_id,ch.id from public.loan_schedule_policy_charges ch where ch.schedule_id=s.id and not exists(select 1 from public.loan_cash_event_policy_charges l join public.loan_cash_events old_event on old_event.id=l.event_id where l.charge_id=ch.id and old_event.reversed_at is null);';
 if position(original in definition)=0 then raise exception 'loan obligation allocation point not found'; end if; definition:=replace(definition,original,updated);
 original:='jsonb_build_object(''contract_id'',c.id,''schedule_id'',s.id,''amount'',total,''finance_operation_id'',op,''reference'',trim(p_reference))'; updated:='jsonb_build_object(''contract_id'',c.id,''schedule_id'',s.id,''amount'',(select amount from public.loan_cash_events where id=p_id),''finance_operation_id'',op,''reference'',trim(p_reference))';
 if position(original in definition)=0 then raise exception 'loan cash event audit payload not found'; end if; definition:=replace(definition,original,updated);
 execute definition;
end;
$$;

revoke all on function public.request_loan_schedule_extension(uuid,uuid,date,text),public.review_loan_schedule_extension(uuid,text,text),public.calculate_loan_policy_fee(uuid,uuid,numeric,numeric,date,uuid) from public,anon;
grant execute on function public.request_loan_schedule_extension(uuid,uuid,date,text),public.review_loan_schedule_extension(uuid,text,text),public.calculate_loan_policy_fee(uuid,uuid,numeric,numeric,date,uuid) to authenticated;
