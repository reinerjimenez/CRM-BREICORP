create table public.loan_contracts (
 id uuid primary key default gen_random_uuid(), application_id uuid not null unique references public.loan_applications(id) on delete restrict,
 proposal_id uuid not null references public.loan_application_proposals(id) on delete restrict,
 principal numeric(18,2) not null check(principal>0), currency text not null check(currency in ('PEN','USD')),
 term_months integer not null check(term_months between 1 and 360), borrower_monthly_interest numeric(18,2) not null check(borrower_monthly_interest>=0),
 company_monthly_interest numeric(18,2) not null default 0 check(company_monthly_interest>=0), first_due_date date,
 status text not null default 'draft' check(status in ('draft','active','cancelled')),
 terms_snapshot jsonb not null check(jsonb_typeof(terms_snapshot)='object'), created_by uuid not null references public.profiles(id),
 activated_by uuid references public.profiles(id), activated_at timestamptz, created_at timestamptz not null default now(),
 check((status='active')=(activated_by is not null and activated_at is not null and first_due_date is not null))
);
create table public.loan_contract_investors (
 contract_id uuid not null references public.loan_contracts(id) on delete restrict, person_id uuid not null references public.people(id) on delete restrict,
 contribution_amount numeric(18,2) not null check(contribution_amount>0), monthly_rate numeric(9,6) not null check(monthly_rate between 0 and 100),
 monthly_interest numeric(18,2) not null check(monthly_interest>=0), created_by uuid not null references public.profiles(id), created_at timestamptz not null default now(),
 primary key(contract_id,person_id)
);
create table public.loan_disbursement_evidence (
 id uuid primary key default gen_random_uuid(), contract_id uuid not null unique references public.loan_contracts(id) on delete restrict,
 amount numeric(18,2) not null check(amount>0), disbursed_at date not null, evidence_reference text not null check(length(trim(evidence_reference)) between 3 and 240),
 evidence_document_id uuid references public.documents(id) on delete restrict,
 status text not null default 'pending' check(status in ('pending','verified','observed')),
 created_by uuid not null references public.profiles(id), verified_by uuid references public.profiles(id), verified_at timestamptz, review_note text,
 created_at timestamptz not null default now(), check((status='pending')=(verified_by is null and verified_at is null))
);
create table public.loan_schedule (
 id uuid primary key default gen_random_uuid(), contract_id uuid not null references public.loan_contracts(id) on delete restrict,
 period_number integer not null check(period_number>0), due_date date not null, borrower_interest numeric(18,2) not null check(borrower_interest>=0),
 principal_due numeric(18,2) not null check(principal_due>=0), total_due numeric(18,2) not null check(total_due=borrower_interest+principal_due),
 created_at timestamptz not null default now(), unique(contract_id,period_number), unique(contract_id,due_date)
);
create table public.loan_schedule_investor_rights (
 schedule_id uuid not null references public.loan_schedule(id) on delete restrict, person_id uuid not null references public.people(id) on delete restrict,
 interest_due numeric(18,2) not null check(interest_due>=0), principal_due numeric(18,2) not null default 0 check(principal_due>=0), primary key(schedule_id,person_id)
);

alter table public.loan_contracts enable row level security;
alter table public.loan_contract_investors enable row level security;
alter table public.loan_disbursement_evidence enable row level security;
alter table public.loan_schedule enable row level security;
alter table public.loan_schedule_investor_rights enable row level security;
revoke all on public.loan_contracts,public.loan_contract_investors,public.loan_disbursement_evidence,public.loan_schedule,public.loan_schedule_investor_rights from public,anon,authenticated;
grant select on public.loan_contracts,public.loan_contract_investors,public.loan_disbursement_evidence,public.loan_schedule,public.loan_schedule_investor_rights to authenticated;
create policy loan_contracts_read on public.loan_contracts for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
create policy loan_contract_investors_read on public.loan_contract_investors for select to authenticated using(exists(select 1 from public.loan_contracts c join public.loan_applications a on a.id=c.application_id where c.id=contract_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
create policy loan_disbursement_evidence_read on public.loan_disbursement_evidence for select to authenticated using(exists(select 1 from public.loan_contracts c join public.loan_applications a on a.id=c.application_id where c.id=contract_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
create policy loan_schedule_read on public.loan_schedule for select to authenticated using(exists(select 1 from public.loan_contracts c join public.loan_applications a on a.id=c.application_id where c.id=contract_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
create policy loan_schedule_rights_read on public.loan_schedule_investor_rights for select to authenticated using(exists(select 1 from public.loan_schedule s join public.loan_contracts c on c.id=s.contract_id join public.loan_applications a on a.id=c.application_id where s.id=schedule_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));

create function public.create_loan_contract(p_application uuid,p_proposal uuid,p_term_months integer) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); app public.loan_applications%rowtype; proposal public.loan_application_proposals%rowtype; principal_value numeric; interest_value numeric; result uuid;
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or not public.has_permission('capital.manage') then raise exception 'not authorized' using errcode='42501'; end if;
 select * into app from public.loan_applications where id=p_application for share; select * into proposal from public.loan_application_proposals where id=p_proposal and application_id=p_application and status='approved' for share;
 if app.id is null or app.status<>'formalized' or proposal.id is null then raise exception 'formalized application and approved proposal required' using errcode='23514'; end if;
 if p_term_months not between 1 and 360 then raise exception 'invalid contract term' using errcode='22023'; end if;
 principal_value:=(proposal.terms_snapshot->>'principal')::numeric; interest_value:=(proposal.terms_snapshot->'results'->>'monthly_interest')::numeric;
 if principal_value<>app.requested_principal or proposal.terms_snapshot->>'currency'<>app.currency or interest_value<0 then raise exception 'approved proposal does not match application' using errcode='22023'; end if;
 insert into public.loan_contracts(application_id,proposal_id,principal,currency,term_months,borrower_monthly_interest,terms_snapshot,created_by)
 values(app.id,proposal.id,principal_value,app.currency,p_term_months,interest_value,proposal.terms_snapshot,actor) returning id into result;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.loan_contract.created','loan_contract',result::text,app.company_id,jsonb_build_object('application',app.id,'proposal',proposal.id,'principal',principal_value,'term_months',p_term_months));
 return result;
end; $$;

create function public.add_loan_contract_investor(p_contract uuid,p_person uuid,p_contribution numeric,p_monthly_rate numeric) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); c public.loan_contracts%rowtype; app public.loan_applications%rowtype; right_value numeric;
begin
 select * into c from public.loan_contracts where id=p_contract for update; select * into app from public.loan_applications where id=c.application_id;
 if actor is null or c.id is null or c.status<>'draft' or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_contribution is null or p_contribution<=0 or p_monthly_rate is null or p_monthly_rate not between 0 and 100 or not exists(select 1 from public.loan_application_investors where application_id=app.id and person_id=p_person) then raise exception 'invalid investor allocation' using errcode='22023'; end if;
 right_value:=round(p_contribution*p_monthly_rate/100,2);
 insert into public.loan_contract_investors(contract_id,person_id,contribution_amount,monthly_rate,monthly_interest,created_by) values(c.id,p_person,p_contribution,p_monthly_rate,right_value,actor)
 on conflict(contract_id,person_id) do update set contribution_amount=excluded.contribution_amount,monthly_rate=excluded.monthly_rate,monthly_interest=excluded.monthly_interest,created_by=actor,created_at=clock_timestamp();
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.loan_investor_allocated','loan_contract',c.id::text,app.company_id,jsonb_build_object('person',p_person,'contribution',p_contribution,'monthly_rate',p_monthly_rate,'monthly_interest',right_value));
end; $$;

create function public.record_loan_disbursement_evidence(p_contract uuid,p_amount numeric,p_disbursed_at date,p_reference text,p_document uuid default null) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); c public.loan_contracts%rowtype; app public.loan_applications%rowtype; result uuid;
begin
 select * into c from public.loan_contracts where id=p_contract for update; select * into app from public.loan_applications where id=c.application_id;
 if actor is null or c.id is null or c.status<>'draft' or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_amount is null or p_amount<=0 or p_disbursed_at is null or length(trim(p_reference)) not between 3 and 240 then raise exception 'invalid disbursement evidence' using errcode='22023'; end if;
 if p_document is not null and not exists(select 1 from public.documents where id=p_document and status='active' and company_id=app.company_id and resource_type='loan_application' and resource_id=app.id) then raise exception 'evidence document not linked to application' using errcode='42501'; end if;
 insert into public.loan_disbursement_evidence(contract_id,amount,disbursed_at,evidence_reference,evidence_document_id,created_by) values(c.id,p_amount,p_disbursed_at,trim(p_reference),p_document,actor)
 on conflict(contract_id) do update set amount=excluded.amount,disbursed_at=excluded.disbursed_at,evidence_reference=excluded.evidence_reference,evidence_document_id=excluded.evidence_document_id,status='pending',verified_by=null,verified_at=null,review_note=null,created_by=actor,created_at=clock_timestamp()
 where loan_disbursement_evidence.status='observed' returning id into result;
 if result is null then raise exception 'disbursement evidence already registered' using errcode='23505'; end if;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.loan_disbursement_recorded','loan_contract',c.id::text,app.company_id,jsonb_build_object('amount',p_amount,'date',p_disbursed_at,'evidence_reference',p_reference));
 return result;
end; $$;

create function public.review_loan_disbursement(p_evidence uuid,p_status text,p_note text default null) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); d public.loan_disbursement_evidence%rowtype; c public.loan_contracts%rowtype; app public.loan_applications%rowtype;
begin
 select * into d from public.loan_disbursement_evidence where id=p_evidence for update; select * into c from public.loan_contracts where id=d.contract_id; select * into app from public.loan_applications where id=c.application_id;
 if actor is null or d.id is null or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or actor=d.created_by then raise exception 'independent authorized review required' using errcode='42501'; end if;
 if d.status<>'pending' or p_status not in ('verified','observed') or (p_status='observed' and length(trim(coalesce(p_note,'')))<2) then raise exception 'invalid disbursement review' using errcode='22023'; end if;
 update public.loan_disbursement_evidence set status=p_status,review_note=nullif(trim(p_note),''),verified_by=actor,verified_at=clock_timestamp() where id=d.id;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.loan_disbursement_reviewed','loan_contract',c.id::text,app.company_id,jsonb_build_object('evidence',d.id,'status',p_status));
end; $$;

create function public.activate_loan_contract(p_contract uuid,p_first_due_date date) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); c public.loan_contracts%rowtype; app public.loan_applications%rowtype; d public.loan_disbursement_evidence%rowtype; raised_total numeric; right_total numeric; period integer; schedule_id uuid; day_of_month integer; month_start date; due date;
begin
 select * into c from public.loan_contracts where id=p_contract for update; select * into app from public.loan_applications where id=c.application_id;
 if actor is null or c.id is null or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if c.status='active' then if c.first_due_date=p_first_due_date then return; else raise exception 'active contract schedule is immutable' using errcode='23505'; end if; end if;
 if c.status<>'draft' or p_first_due_date is null then raise exception 'draft contract and first due date required' using errcode='22023'; end if;
 select * into d from public.loan_disbursement_evidence where contract_id=c.id and status='verified' for share;
 if d.id is null or d.amount<>c.principal or p_first_due_date<=d.disbursed_at then raise exception 'verified full-principal disbursement evidence required' using errcode='23514'; end if;
 select coalesce(sum(contribution_amount),0),coalesce(sum(monthly_interest),0) into raised_total,right_total from public.loan_contract_investors where contract_id=c.id;
 if raised_total<>c.principal then raise exception 'investor contributions must equal principal' using errcode='23514'; end if;
 if right_total>c.borrower_monthly_interest then raise exception 'investor monthly rights exceed borrower interest' using errcode='23514'; end if;
 day_of_month:=extract(day from p_first_due_date)::integer;
 for period in 1..c.term_months loop
  month_start:=(date_trunc('month',p_first_due_date)+make_interval(months=>period-1))::date;
  due:=least(month_start+day_of_month-1,(month_start+interval '1 month - 1 day')::date);
  insert into public.loan_schedule(contract_id,period_number,due_date,borrower_interest,principal_due,total_due)
  values(c.id,period,due,c.borrower_monthly_interest,case when period=c.term_months then c.principal else 0 end,c.borrower_monthly_interest+case when period=c.term_months then c.principal else 0 end) returning id into schedule_id;
  insert into public.loan_schedule_investor_rights(schedule_id,person_id,interest_due,principal_due) select schedule_id,person_id,monthly_interest,case when period=c.term_months then contribution_amount else 0 end from public.loan_contract_investors where contract_id=c.id;
 end loop;
 update public.loan_contracts set status='active',first_due_date=p_first_due_date,company_monthly_interest=c.borrower_monthly_interest-right_total,
  terms_snapshot=terms_snapshot||jsonb_build_object('final_principal',c.principal,'term_months',c.term_months,'borrower_monthly_interest',c.borrower_monthly_interest,'investor_monthly_rights',right_total,'company_monthly_interest',c.borrower_monthly_interest-right_total,'allocations',(select coalesce(jsonb_agg(jsonb_build_object('person_id',person_id,'contribution',contribution_amount,'monthly_rate',monthly_rate,'monthly_interest',monthly_interest) order by person_id),'[]'::jsonb) from public.loan_contract_investors where contract_id=c.id)),
  activated_by=actor,activated_at=clock_timestamp() where id=c.id;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.loan_contract.activated','loan_contract',c.id::text,app.company_id,jsonb_build_object('principal',c.principal,'raised',raised_total,'term_months',c.term_months,'first_due_date',p_first_due_date,'monthly_investor_rights',right_total));
end; $$;

revoke all on function public.create_loan_contract(uuid,uuid,integer),public.add_loan_contract_investor(uuid,uuid,numeric,numeric),public.record_loan_disbursement_evidence(uuid,numeric,date,text,uuid),public.review_loan_disbursement(uuid,text,text),public.activate_loan_contract(uuid,date) from public,anon;
grant execute on function public.create_loan_contract(uuid,uuid,integer),public.add_loan_contract_investor(uuid,uuid,numeric,numeric),public.record_loan_disbursement_evidence(uuid,numeric,date,text,uuid),public.review_loan_disbursement(uuid,text,text),public.activate_loan_contract(uuid,date) to authenticated;
