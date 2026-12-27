create table public.loan_schedule_obligations (
 schedule_id uuid primary key references public.loan_schedule(id) on delete restrict,
 obligation_id uuid not null unique references public.finance_obligations(id) on delete restrict,
 created_at timestamptz not null default now()
);

create table public.loan_principal_coverages (
 id uuid primary key default gen_random_uuid(), contract_id uuid not null references public.loan_contracts(id) on delete restrict,
 schedule_id uuid not null references public.loan_schedule(id) on delete restrict, maximum_amount numeric(18,2) not null check(maximum_amount>0),
 agreement_reference text not null check(length(trim(agreement_reference)) between 3 and 240),
 status text not null default 'pending' check(status in ('pending','approved','observed')),
 requested_by uuid not null references public.profiles(id), approved_by uuid references public.profiles(id), approved_at timestamptz,
 review_note text, created_at timestamptz not null default now(),
 unique(contract_id,schedule_id), check((status='pending')=(approved_by is null and approved_at is null))
);

create table public.loan_cash_events (
 id uuid primary key, company_id uuid not null references public.companies(id), contract_id uuid not null references public.loan_contracts(id) on delete restrict,
 schedule_id uuid not null references public.loan_schedule(id) on delete restrict,
 event_type text not null check(event_type in ('borrower_collection','investor_interest_settlement','investor_principal_settlement','interest_advance','principal_advance')),
 person_id uuid references public.people(id) on delete restrict, amount numeric(18,2) not null check(amount>0),
 borrower_interest numeric(18,2) not null default 0 check(borrower_interest>=0), principal_amount numeric(18,2) not null default 0 check(principal_amount>=0),
 investor_interest numeric(18,2) not null default 0 check(investor_interest>=0), company_interest numeric(18,2) not null default 0 check(company_interest>=0),
 cash_account_id uuid not null references public.finance_accounts(id), category_id uuid not null references public.finance_categories(id),
 finance_operation_id uuid not null unique references public.finance_operations(id) on delete restrict,
 reference text not null check(length(trim(reference)) between 3 and 240), occurred_at timestamptz not null,
 created_by uuid not null references public.profiles(id), created_at timestamptz not null default now(), reversed_at timestamptz,
 reversed_by uuid references public.profiles(id), reversal_reason text,
 unique(company_id,id), check((event_type='borrower_collection')=(borrower_interest+principal_amount>0)),
 check((event_type in ('investor_interest_settlement','investor_principal_settlement','interest_advance','principal_advance'))=(person_id is not null)),
 check((reversed_at is null)=(reversed_by is null and reversal_reason is null))
);
create index loan_cash_events_schedule_idx on public.loan_cash_events(schedule_id,event_type,created_at);

create table public.loan_cash_event_rights (
 event_id uuid not null references public.loan_cash_events(id) on delete restrict, person_id uuid not null references public.people(id) on delete restrict,
 interest_amount numeric(18,2) not null default 0 check(interest_amount>=0), principal_amount numeric(18,2) not null default 0 check(principal_amount>=0),
 primary key(event_id,person_id)
);
create table public.loan_advance_recoveries (
 id uuid primary key default gen_random_uuid(), advance_event_id uuid not null references public.loan_cash_events(id) on delete restrict,
 collection_event_id uuid not null references public.loan_cash_events(id) on delete restrict, amount numeric(18,2) not null check(amount>0),
 created_at timestamptz not null default now(), unique(advance_event_id,collection_event_id)
);
create table public.loan_cash_event_reversals (
 id uuid primary key, event_id uuid not null unique references public.loan_cash_events(id) on delete restrict,
 reversal_operation_id uuid not null unique references public.finance_operations(id) on delete restrict,
 reason text not null check(length(trim(reason)) between 3 and 240), actor_id uuid not null references public.profiles(id), created_at timestamptz not null default now()
);
create table public.loan_allocation_reversals (
 id uuid primary key default gen_random_uuid(), allocation_id uuid not null unique references public.obligation_allocations(id) on delete restrict,
 amount numeric(18,2) not null check(amount>0), reversal_id uuid not null unique references public.loan_cash_event_reversals(id) on delete restrict,
 created_at timestamptz not null default now()
);

alter table public.loan_schedule_obligations enable row level security;
alter table public.loan_principal_coverages enable row level security;
alter table public.loan_cash_events enable row level security;
alter table public.loan_cash_event_rights enable row level security;
alter table public.loan_advance_recoveries enable row level security;
alter table public.loan_cash_event_reversals enable row level security;
alter table public.loan_allocation_reversals enable row level security;
revoke all on public.loan_schedule_obligations,public.loan_principal_coverages,public.loan_cash_events,public.loan_cash_event_rights,public.loan_advance_recoveries,public.loan_cash_event_reversals,public.loan_allocation_reversals from public,anon,authenticated;
grant select on public.loan_schedule_obligations,public.loan_principal_coverages,public.loan_cash_events,public.loan_cash_event_rights,public.loan_advance_recoveries,public.loan_cash_event_reversals,public.loan_allocation_reversals to authenticated;
create policy loan_schedule_obligations_read on public.loan_schedule_obligations for select to authenticated using(exists(select 1 from public.loan_schedule s join public.loan_contracts c on c.id=s.contract_id join public.loan_applications a on a.id=c.application_id where s.id=schedule_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
create policy loan_principal_coverages_read on public.loan_principal_coverages for select to authenticated using(exists(select 1 from public.loan_contracts c join public.loan_applications a on a.id=c.application_id where c.id=contract_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
create policy loan_cash_events_read on public.loan_cash_events for select to authenticated using(public.has_permission('capital.read',company_id) or public.has_permission('capital.manage'));
create policy loan_cash_event_rights_read on public.loan_cash_event_rights for select to authenticated using(exists(select 1 from public.loan_cash_events e where e.id=event_id and (public.has_permission('capital.read',e.company_id) or public.has_permission('capital.manage'))));
create policy loan_advance_recoveries_read on public.loan_advance_recoveries for select to authenticated using(exists(select 1 from public.loan_cash_events e where e.id=collection_event_id and (public.has_permission('capital.read',e.company_id) or public.has_permission('capital.manage'))));
create policy loan_cash_event_reversals_read on public.loan_cash_event_reversals for select to authenticated using(exists(select 1 from public.loan_cash_events e where e.id=event_id and (public.has_permission('capital.read',e.company_id) or public.has_permission('capital.manage'))));
create policy loan_allocation_reversals_read on public.loan_allocation_reversals for select to authenticated using(exists(select 1 from public.obligation_allocations a where a.id=allocation_id and public.has_permission('finance.read',a.company_id)));

create or replace view public.finance_obligation_balances with(security_invoker=true) as
select o.id,o.company_id,o.obligation_type,o.description,o.counterparty,o.due_date,o.total_amount::text as total_amount,
 (o.total_amount-coalesce(sum(a.amount),0)+coalesce((select sum(ar.amount) from public.obligation_allocations ax join public.loan_allocation_reversals ar on ar.allocation_id=ax.id where ax.obligation_id=o.id),0))::numeric(18,2)::text as pending_amount
from public.finance_obligations o left join public.obligation_allocations a on a.obligation_id=o.id and a.company_id=o.company_id group by o.id;

create or replace function public.allocate_obligation(p_obligation_id uuid,p_operation_id uuid,p_amount numeric) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); obligation public.finance_obligations%rowtype; operation public.finance_operations%rowtype; allocated numeric; operation_allocated numeric; result uuid;
begin
 select * into obligation from public.finance_obligations where id=p_obligation_id for update; select * into operation from public.finance_operations where id=p_operation_id;
 if actor is null or obligation.id is null or operation.id is null or operation.company_id<>obligation.company_id or not public.has_permission('finance.write',obligation.company_id) then raise exception 'not authorized' using errcode='42501'; end if;
 if (obligation.obligation_type='receivable' and operation.operation_type<>'income') or (obligation.obligation_type='payable' and operation.operation_type<>'expense') or p_amount is null or p_amount<=0 then raise exception 'movement type mismatch' using errcode='22023'; end if;
 perform pg_advisory_xact_lock(hashtextextended(p_obligation_id::text,3));
 select coalesce(sum(a.amount),0)-coalesce((select sum(r.amount) from public.obligation_allocations ax join public.loan_allocation_reversals r on r.allocation_id=ax.id where ax.obligation_id=p_obligation_id),0) into allocated from public.obligation_allocations a where a.obligation_id=p_obligation_id;
 select coalesce(sum(a.amount),0)-coalesce((select sum(r.amount) from public.obligation_allocations ax join public.loan_allocation_reversals r on r.allocation_id=ax.id where ax.operation_id=p_operation_id),0) into operation_allocated from public.obligation_allocations a where a.operation_id=p_operation_id;
 if allocated+p_amount>obligation.total_amount or operation_allocated+p_amount>operation.amount then raise exception 'allocation exceeds available amount' using errcode='22003'; end if;
 insert into public.obligation_allocations(company_id,obligation_id,operation_id,amount,created_by) values(obligation.company_id,p_obligation_id,p_operation_id,p_amount,actor) returning id into result;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'finance.obligation.allocated','obligation',p_obligation_id::text,obligation.company_id,jsonb_build_object('amount',p_amount,'operation_id',p_operation_id));
 return result;
end; $$;

create function public.create_loan_schedule_obligation() returns trigger language plpgsql security definer set search_path='' as $$
declare c public.loan_contracts%rowtype; app public.loan_applications%rowtype; borrower text; obligation uuid;
begin
 select * into c from public.loan_contracts where id=new.contract_id;
 select * into app from public.loan_applications where id=c.application_id;
 select full_name into borrower from public.people where id=app.applicant_person_id;
 insert into public.finance_obligations(company_id,obligation_type,description,counterparty,total_amount,due_date,source_type,source_id,created_by)
 values(app.company_id,'receivable','Cuota de crédito '||new.period_number,coalesce(borrower,'Prestatario'),new.total_due,new.due_date,'capital_loan_schedule',new.id,(select auth.uid())) returning id into obligation;
 insert into public.loan_schedule_obligations(schedule_id,obligation_id) values(new.id,obligation);
 return new;
end; $$;
create trigger loan_schedule_obligation_after_insert after insert on public.loan_schedule for each row execute function public.create_loan_schedule_obligation();

create function public.request_loan_principal_coverage(p_id uuid,p_contract uuid,p_schedule uuid,p_maximum numeric,p_reference text) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); c public.loan_contracts%rowtype; app public.loan_applications%rowtype; s public.loan_schedule%rowtype; saved public.loan_principal_coverages%rowtype;
begin
 select * into c from public.loan_contracts where id=p_contract; select * into app from public.loan_applications where id=c.application_id; select * into s from public.loan_schedule where id=p_schedule and contract_id=c.id;
 if actor is null or c.id is null or s.id is null or c.status<>'active' or not public.has_permission('capital.manage',app.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_maximum is null or p_maximum<=0 or p_maximum>s.principal_due or length(trim(p_reference)) not between 3 and 240 then raise exception 'invalid coverage request' using errcode='22023'; end if;
 select * into saved from public.loan_principal_coverages where contract_id=c.id and schedule_id=s.id for update;
 if saved.id is not null and saved.status='approved' then raise exception 'approved coverage is immutable' using errcode='23505'; end if;
 if saved.id is not null and saved.requested_by=actor then
  update public.loan_principal_coverages set maximum_amount=p_maximum,agreement_reference=trim(p_reference),status='pending',approved_by=null,approved_at=null,review_note=null where id=saved.id returning id into saved.id;
  return saved.id;
 end if;
 insert into public.loan_principal_coverages(id,contract_id,schedule_id,maximum_amount,agreement_reference,requested_by) values(coalesce(p_id,gen_random_uuid()),c.id,s.id,p_maximum,trim(p_reference),actor) returning * into saved;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.loan_principal_coverage.requested','loan_principal_coverage',saved.id::text,app.company_id,jsonb_build_object('contract_id',c.id,'schedule_id',s.id,'maximum_amount',p_maximum));
 return saved.id;
end; $$;

create function public.review_loan_principal_coverage(p_coverage uuid,p_status text,p_note text default null) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); coverage public.loan_principal_coverages%rowtype; c public.loan_contracts%rowtype; app public.loan_applications%rowtype;
begin
 select * into coverage from public.loan_principal_coverages where id=p_coverage for update; select * into c from public.loan_contracts where id=coverage.contract_id; select * into app from public.loan_applications where id=c.application_id;
 if actor is null or coverage.id is null or coverage.status<>'pending' or coverage.requested_by=actor or not public.has_permission('capital.manage',app.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'independent authorized review required' using errcode='42501'; end if;
 if p_status not in ('approved','observed') or (p_status='observed' and length(trim(coalesce(p_note,'')))<3) then raise exception 'invalid coverage review' using errcode='22023'; end if;
 update public.loan_principal_coverages set status=p_status,approved_by=actor,approved_at=clock_timestamp(),review_note=nullif(trim(p_note),'') where id=coverage.id;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.loan_principal_coverage.'||p_status,'loan_principal_coverage',coverage.id::text,app.company_id,jsonb_build_object('maximum_amount',coverage.maximum_amount,'schedule_id',coverage.schedule_id));
end; $$;

create function public.record_loan_cash_event(p_id uuid,p_contract uuid,p_schedule uuid,p_event_type text,p_account uuid,p_category uuid,p_person uuid,p_interest numeric,p_principal numeric,p_amount numeric,p_reference text,p_occurred_at timestamptz) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); c public.loan_contracts%rowtype; app public.loan_applications%rowtype; s public.loan_schedule%rowtype; acct public.finance_accounts%rowtype; op uuid; obligation uuid; saved public.loan_cash_events%rowtype; total numeric; investor_right numeric; company_right numeric; previous_interest numeric; previous_principal numeric; paid_investor numeric; remaining numeric; advance public.loan_cash_events%rowtype; person_right record; right_interest numeric; right_principal numeric;
begin
 select * into c from public.loan_contracts where id=p_contract; select * into app from public.loan_applications where id=c.application_id; select * into s from public.loan_schedule where id=p_schedule and contract_id=c.id;
 if actor is null or c.id is null or s.id is null or c.status<>'active' or not public.has_permission('capital.manage',app.company_id) or not public.has_permission('finance.write',app.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_id is null or p_occurred_at is null or p_event_type not in ('borrower_collection','investor_interest_settlement','investor_principal_settlement','interest_advance','principal_advance') or length(trim(p_reference)) not between 3 and 240 then raise exception 'invalid loan cash event' using errcode='22023'; end if;
 select * into acct from public.finance_accounts where id=p_account and company_id=app.company_id and active and opening_status<>'pending' and currency_code=c.currency and fund_kind='own';
 if acct.id is null or not exists(select 1 from public.finance_categories where id=p_category and company_id=app.company_id and active and flow_type in (case when p_event_type='borrower_collection' then 'income' else 'expense' end,'both')) then raise exception 'eligible own account and category required' using errcode='23503'; end if;
 select * into saved from public.loan_cash_events where id=p_id;
 if saved.id is not null then
  if saved.reversed_at is not null then raise exception 'loan event already reversed' using errcode='23505'; end if;
  if row(saved.contract_id,saved.schedule_id,saved.event_type,saved.person_id,saved.amount,saved.reference,saved.cash_account_id,saved.category_id) is distinct from row(p_contract,p_schedule,p_event_type,p_person,case when p_event_type='borrower_collection' then p_interest+p_principal else p_amount end,trim(p_reference),p_account,p_category) then raise exception 'idempotency conflict' using errcode='23505'; end if;
  return saved.id;
 end if;
 if p_event_type='borrower_collection' then
  if p_interest is null or p_principal is null or p_interest<0 or p_principal<0 or p_interest<>round(p_interest,2) or p_principal<>round(p_principal,2) or p_interest+p_principal<=0 then raise exception 'invalid collection amount' using errcode='22023'; end if;
   select coalesce(sum(borrower_interest),0),coalesce(sum(principal_amount),0),coalesce(sum(investor_interest),0) into previous_interest,previous_principal,paid_investor from public.loan_cash_events where schedule_id=s.id and event_type='borrower_collection' and reversed_at is null;
  if previous_interest+p_interest>s.borrower_interest or previous_principal+p_principal>s.principal_due or (p_principal>0 and s.principal_due=0) then raise exception 'collection exceeds scheduled balance' using errcode='22003'; end if;
   select coalesce(sum(interest_due),0) into investor_right from public.loan_schedule_investor_rights where schedule_id=s.id;
  investor_right:=case when s.borrower_interest=0 then 0 when previous_interest+p_interest=s.borrower_interest then investor_right-paid_investor else round(investor_right*p_interest/s.borrower_interest,2) end;
  company_right:=p_interest-investor_right; total:=p_interest+p_principal;
 elsif p_event_type in ('investor_interest_settlement','investor_principal_settlement','interest_advance','principal_advance') then
  if p_person is null or p_amount is null or p_amount<=0 or p_amount<>round(p_amount,2) or not exists(select 1 from public.loan_schedule_investor_rights where schedule_id=s.id and person_id=p_person) then raise exception 'invalid investor event' using errcode='22023'; end if;
  if p_event_type in ('investor_interest_settlement','interest_advance') then
   select interest_due into investor_right from public.loan_schedule_investor_rights where schedule_id=s.id and person_id=p_person;
   select coalesce(sum(r.interest_amount),0) into previous_interest from public.loan_cash_event_rights r join public.loan_cash_events e on e.id=r.event_id where e.schedule_id=s.id and e.reversed_at is null and r.person_id=p_person;
   select coalesce(sum(amount),0) into previous_principal from public.loan_cash_events where schedule_id=s.id and person_id=p_person and reversed_at is null and event_type in ('interest_advance','investor_interest_settlement');
   if p_event_type='investor_interest_settlement' and p_amount>previous_interest-previous_principal then raise exception 'interest settlement exceeds collected and unpaid rights' using errcode='22003'; end if;
   if p_event_type='interest_advance' and p_amount>investor_right-previous_interest-coalesce((select sum(amount) from public.loan_cash_events where schedule_id=s.id and person_id=p_person and event_type='interest_advance' and reversed_at is null),0) then raise exception 'interest advance exceeds uncovered rights' using errcode='22003'; end if;
  else
   select principal_due into investor_right from public.loan_schedule_investor_rights where schedule_id=s.id and person_id=p_person;
   select coalesce(sum(r.principal_amount),0) into previous_interest from public.loan_cash_event_rights r join public.loan_cash_events e on e.id=r.event_id where e.schedule_id=s.id and e.reversed_at is null and r.person_id=p_person;
   select coalesce(sum(amount),0) into previous_principal from public.loan_cash_events where schedule_id=s.id and person_id=p_person and reversed_at is null and event_type in ('principal_advance','investor_principal_settlement');
   if p_event_type='investor_principal_settlement' and p_amount>previous_interest-previous_principal then raise exception 'principal settlement exceeds collected and unpaid rights' using errcode='22003'; end if;
   if p_event_type='principal_advance' and (not exists(select 1 from public.loan_principal_coverages where contract_id=c.id and schedule_id=s.id and status='approved' and maximum_amount>=p_amount+coalesce((select sum(amount) from public.loan_cash_events where schedule_id=s.id and event_type='principal_advance' and reversed_at is null),0)) or p_amount>investor_right-previous_interest-coalesce((select sum(amount) from public.loan_cash_events where schedule_id=s.id and person_id=p_person and event_type='principal_advance' and reversed_at is null),0)) then raise exception 'approved principal coverage and uncovered principal are required' using errcode='23514'; end if;
  end if;
  total:=p_amount;
 else raise exception 'unsupported loan event' using errcode='22023'; end if;
 op:=public.record_finance_operation(p_id,app.company_id,p_account,case when p_event_type='borrower_collection' then 'income' else 'expense' end,total,p_category,null,trim(p_reference),p_occurred_at);
  insert into public.loan_cash_events(id,company_id,contract_id,schedule_id,event_type,person_id,amount,borrower_interest,principal_amount,investor_interest,company_interest,cash_account_id,category_id,finance_operation_id,reference,occurred_at,created_by)
 values(p_id,app.company_id,c.id,s.id,p_event_type,p_person,total,case when p_event_type='borrower_collection' then p_interest else 0 end,case when p_event_type='borrower_collection' then p_principal else 0 end,case when p_event_type='borrower_collection' then investor_right else 0 end,case when p_event_type='borrower_collection' then company_right else 0 end,p_account,p_category,op,trim(p_reference),p_occurred_at,actor);
 if p_event_type='borrower_collection' then
  for person_right in select r.person_id,r.interest_due,r.principal_due from public.loan_schedule_investor_rights r where r.schedule_id=s.id order by r.person_id loop
   right_interest:=case when s.borrower_interest=0 then 0 when previous_interest+p_interest=s.borrower_interest then person_right.interest_due-coalesce((select sum(er.interest_amount) from public.loan_cash_event_rights er join public.loan_cash_events ee on ee.id=er.event_id where ee.schedule_id=s.id and ee.event_type='borrower_collection' and er.person_id=person_right.person_id),0) else round(person_right.interest_due*p_interest/s.borrower_interest,2) end;
   right_principal:=case when s.principal_due=0 then 0 when previous_principal+p_principal=s.principal_due then person_right.principal_due-coalesce((select sum(er.principal_amount) from public.loan_cash_event_rights er join public.loan_cash_events ee on ee.id=er.event_id where ee.schedule_id=s.id and ee.event_type='borrower_collection' and er.person_id=person_right.person_id),0) else round(person_right.principal_due*p_principal/s.principal_due,2) end;
   insert into public.loan_cash_event_rights(event_id,person_id,interest_amount,principal_amount) values(p_id,person_right.person_id,right_interest,right_principal);
   remaining:=right_interest;
    for advance in select e.* from public.loan_cash_events e where e.schedule_id=s.id and e.person_id=person_right.person_id and e.event_type='interest_advance' and e.reversed_at is null order by e.created_at loop
    select greatest(advance.amount-coalesce(sum(x.amount),0),0) into total from public.loan_advance_recoveries x where x.advance_event_id=advance.id;
    if remaining>0 and total>0 then insert into public.loan_advance_recoveries(advance_event_id,collection_event_id,amount) values(advance.id,p_id,least(remaining,total)); remaining:=remaining-least(remaining,total); end if;
   end loop;
   remaining:=right_principal;
    for advance in select e.* from public.loan_cash_events e where e.schedule_id=s.id and e.person_id=person_right.person_id and e.event_type='principal_advance' and e.reversed_at is null order by e.created_at loop
    select greatest(advance.amount-coalesce(sum(x.amount),0),0) into total from public.loan_advance_recoveries x where x.advance_event_id=advance.id;
    if remaining>0 and total>0 then insert into public.loan_advance_recoveries(advance_event_id,collection_event_id,amount) values(advance.id,p_id,least(remaining,total)); remaining:=remaining-least(remaining,total); end if;
   end loop;
  end loop;
  select obligation_id into obligation from public.loan_schedule_obligations where schedule_id=s.id;
  perform public.allocate_obligation(obligation,op,p_interest+p_principal);
 end if;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.loan_cash_event.'||p_event_type,'loan_cash_event',p_id::text,app.company_id,jsonb_build_object('contract_id',c.id,'schedule_id',s.id,'amount',total,'finance_operation_id',op,'reference',trim(p_reference)));
 return p_id;
end; $$;

create function public.reverse_loan_cash_event(p_reversal_id uuid,p_event uuid,p_reason text) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); e public.loan_cash_events%rowtype; c public.loan_contracts%rowtype; app public.loan_applications%rowtype; original public.finance_operations%rowtype; reversal uuid; saved public.loan_cash_event_reversals%rowtype; allocation uuid;
begin
 select * into e from public.loan_cash_events where id=p_event for update; select * into c from public.loan_contracts where id=e.contract_id; select * into app from public.loan_applications where id=c.application_id;
 if actor is null or e.id is null or not public.has_permission('capital.manage',app.company_id) or not public.has_permission('finance.write',app.company_id) or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_reversal_id is null or length(trim(p_reason)) not between 3 and 240 then raise exception 'reversal reason is required' using errcode='22023'; end if;
 select * into saved from public.loan_cash_event_reversals where event_id=e.id;
 if saved.id is not null then if saved.id<>p_reversal_id or saved.reason<>trim(p_reason) then raise exception 'idempotency conflict' using errcode='23505'; end if; return saved.id; end if;
 if e.reversed_at is not null or exists(select 1 from public.loan_cash_events later where later.schedule_id=e.schedule_id and later.id<>e.id and later.reversed_at is null and later.created_at>e.created_at) then raise exception 'only the latest unreversed schedule event can be reversed' using errcode='23514'; end if;
 if exists(select 1 from public.loan_advance_recoveries where collection_event_id=e.id) then raise exception 'event was used to recover an investor advance' using errcode='23514'; end if;
 select * into original from public.finance_operations where id=e.finance_operation_id for update;
 reversal:=public.record_finance_operation(p_reversal_id,app.company_id,e.cash_account_id,case when original.operation_type='income' then 'expense' else 'income' end,e.amount,e.category_id,null,'Reverso: '||trim(p_reason),clock_timestamp());
 insert into public.loan_cash_event_reversals(id,event_id,reversal_operation_id,reason,actor_id) values(p_reversal_id,e.id,reversal,trim(p_reason),actor);
 if e.event_type='borrower_collection' then
  select id into allocation from public.obligation_allocations where operation_id=e.finance_operation_id;
  if allocation is not null then insert into public.loan_allocation_reversals(allocation_id,amount,reversal_id) values(allocation,e.amount,p_reversal_id); end if;
 end if;
 update public.loan_cash_events set reversed_at=clock_timestamp(),reversed_by=actor,reversal_reason=trim(p_reason) where id=e.id;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.loan_cash_event.reversed','loan_cash_event',e.id::text,app.company_id,jsonb_build_object('reversal_id',p_reversal_id,'reversal_operation_id',reversal,'reason',trim(p_reason)));
 return p_reversal_id;
end; $$;

revoke all on function public.request_loan_principal_coverage(uuid,uuid,uuid,numeric,text),public.review_loan_principal_coverage(uuid,text,text),public.record_loan_cash_event(uuid,uuid,uuid,text,uuid,uuid,uuid,numeric,numeric,numeric,text,timestamptz),public.reverse_loan_cash_event(uuid,uuid,text) from public,anon;
grant execute on function public.request_loan_principal_coverage(uuid,uuid,uuid,numeric,text),public.review_loan_principal_coverage(uuid,text,text),public.record_loan_cash_event(uuid,uuid,uuid,text,uuid,uuid,uuid,numeric,numeric,numeric,text,timestamptz),public.reverse_loan_cash_event(uuid,uuid,text) to authenticated;
