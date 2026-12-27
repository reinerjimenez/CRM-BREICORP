create table public.loan_applications (
 id uuid primary key default gen_random_uuid(), company_id uuid not null references public.companies(id) on delete restrict,
 applicant_person_id uuid not null references public.people(id) on delete restrict,
 assigned_to uuid not null references public.profiles(id) on delete restrict,
 external_advisor_person_id uuid references public.people(id) on delete restrict,
 requested_principal numeric(18,2) not null check(requested_principal>0), currency text not null check(currency in ('PEN','USD')),
 status text not null default 'assessment' check(status in ('assessment','review','proposal','approved','formalization','formalized','rejected','cancelled')),
 created_by uuid not null references public.profiles(id), approved_by uuid references public.profiles(id), approved_at timestamptz,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 unique(id,company_id), check((status in ('approved','formalization','formalized'))=(approved_by is not null and approved_at is not null))
);
create index loan_applications_owner_idx on public.loan_applications(assigned_to,updated_at desc);

create table public.loan_collaterals (
 id uuid primary key default gen_random_uuid(), application_id uuid not null references public.loan_applications(id) on delete restrict,
 address text not null check(length(trim(address)) between 5 and 300), registry_code text not null check(length(trim(registry_code)) between 3 and 100),
 appraisal_value numeric(18,2) not null check(appraisal_value>0), currency text not null check(currency in ('PEN','USD')),
 appraisal_date date not null, appraiser text not null check(length(trim(appraiser)) between 2 and 160), created_at timestamptz not null default now()
);

create table public.loan_application_owners (
 application_id uuid not null references public.loan_applications(id) on delete restrict,
 person_id uuid not null references public.people(id) on delete restrict,
 consent_status text not null default 'pending' check(consent_status in ('pending','approved','rejected')),
 consent_document_id uuid references public.documents(id) on delete restrict,
 consented_by uuid references public.profiles(id), consented_at timestamptz,
 primary key(application_id,person_id), check((consent_status='pending')=(consented_by is null and consented_at is null and consent_document_id is null))
);

create table public.loan_application_documents (
 id uuid primary key default gen_random_uuid(), application_id uuid not null references public.loan_applications(id) on delete restrict,
 owner_person_id uuid references public.people(id) on delete restrict, category text not null check(category in ('applicant_id','property_title','appraisal_report','owner_consent','other')),
 document_id uuid not null unique references public.documents(id) on delete restrict,
 review_status text not null default 'pending' check(review_status in ('pending','accepted','observed')),
 review_note text, required boolean not null default false,
 created_by uuid not null references public.profiles(id), reviewed_by uuid references public.profiles(id), reviewed_at timestamptz, created_at timestamptz not null default now(),
 check((review_status='pending')=(reviewed_by is null and reviewed_at is null))
);
create index loan_application_docs_app_idx on public.loan_application_documents(application_id,category,created_at desc);
create table public.loan_application_requirements (
 id uuid primary key default gen_random_uuid(), application_id uuid not null references public.loan_applications(id) on delete restrict,
 owner_person_id uuid references public.people(id) on delete restrict,
 category text not null check(category in ('applicant_id','property_title','appraisal_report','owner_consent')),
 required boolean not null default true, unique(application_id,category,owner_person_id)
);

create table public.loan_application_observations (
 id uuid primary key default gen_random_uuid(), application_id uuid not null references public.loan_applications(id) on delete restrict,
 author_id uuid not null references public.profiles(id), observation text not null check(length(trim(observation)) between 2 and 2000),
 created_at timestamptz not null default now()
);
create table public.loan_application_investors (
 application_id uuid not null references public.loan_applications(id) on delete restrict,
 person_id uuid not null references public.people(id) on delete restrict,
 created_by uuid not null references public.profiles(id), created_at timestamptz not null default now(), primary key(application_id,person_id)
);
create table public.loan_application_proposals (
 id uuid primary key default gen_random_uuid(), application_id uuid not null references public.loan_applications(id) on delete restrict,
 simulation_id uuid not null references public.capital_simulations(id) on delete restrict, version integer not null check(version>0),
 terms_snapshot jsonb not null check(jsonb_typeof(terms_snapshot)='object'), status text not null default 'proposed' check(status in ('proposed','approved','rejected')),
 created_by uuid not null references public.profiles(id), approved_by uuid references public.profiles(id), approved_at timestamptz, created_at timestamptz not null default now(),
 unique(application_id,version), check((status='approved')=(approved_by is not null and approved_at is not null))
);

alter table public.loan_applications enable row level security;
alter table public.loan_collaterals enable row level security;
alter table public.loan_application_owners enable row level security;
alter table public.loan_application_documents enable row level security;
alter table public.loan_application_requirements enable row level security;
alter table public.loan_application_observations enable row level security;
alter table public.loan_application_investors enable row level security;
alter table public.loan_application_proposals enable row level security;
revoke all on public.loan_applications,public.loan_collaterals,public.loan_application_owners,public.loan_application_documents,public.loan_application_requirements,public.loan_application_observations,public.loan_application_investors,public.loan_application_proposals from public,anon,authenticated;
grant select on public.loan_applications,public.loan_collaterals,public.loan_application_owners,public.loan_application_documents,public.loan_application_requirements,public.loan_application_observations,public.loan_application_investors,public.loan_application_proposals to authenticated;

create policy loan_applications_read on public.loan_applications for select to authenticated using(public.has_permission('capital.read',company_id,null,'loan_application',id) or public.has_permission('capital.manage'));
create policy loan_collaterals_read on public.loan_collaterals for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
create policy loan_owners_read on public.loan_application_owners for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
create policy loan_documents_read on public.loan_application_documents for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
create policy loan_requirements_read on public.loan_application_requirements for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
create policy loan_observations_read on public.loan_application_observations for select to authenticated using(public.has_permission('capital.manage'));
create policy loan_investors_read on public.loan_application_investors for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
create policy loan_proposals_read on public.loan_application_proposals for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));

create function public.create_loan_application(p_company uuid,p_applicant uuid,p_principal numeric,p_currency text,p_address text,p_registry text,p_appraisal numeric,p_appraisal_currency text,p_appraisal_date date,p_appraiser text,p_owner_ids uuid[],p_advisor uuid default null)
returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); result uuid; owner_ids uuid[]; owner_id uuid;
begin
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or not public.has_permission('capital.manage') then raise exception 'not authorized' using errcode='42501'; end if;
 if not exists(select 1 from public.companies where id=p_company) or not exists(select 1 from public.people where id=p_applicant and company_id=p_company) or (p_advisor is not null and not exists(select 1 from public.people where id=p_advisor and company_id=p_company)) then raise exception 'applicant, advisor or company unavailable' using errcode='22023'; end if;
 if p_principal is null or p_principal<=0 or p_currency not in ('PEN','USD') or p_appraisal is null or p_appraisal<=0 or p_appraisal_currency not in ('PEN','USD') or p_appraisal_date is null or length(trim(p_address)) not between 5 and 300 or length(trim(p_registry)) not between 3 and 100 or length(trim(p_appraiser)) not between 2 and 160 then raise exception 'invalid application or collateral' using errcode='22023'; end if;
 owner_ids:=array(select distinct unnest(coalesce(p_owner_ids,'{}'::uuid[])||array[p_applicant]));
 if exists(select 1 from unnest(owner_ids) x(id) where not exists(select 1 from public.people p where p.id=x.id and p.company_id=p_company)) then raise exception 'property owner outside applicant company' using errcode='22023'; end if;
 insert into public.loan_applications(company_id,applicant_person_id,assigned_to,external_advisor_person_id,requested_principal,currency,created_by) values(p_company,p_applicant,actor,p_advisor,p_principal,p_currency,actor) returning id into result;
 insert into public.loan_collaterals(application_id,address,registry_code,appraisal_value,currency,appraisal_date,appraiser) values(result,trim(p_address),trim(p_registry),p_appraisal,p_appraisal_currency,p_appraisal_date,trim(p_appraiser));
 foreach owner_id in array owner_ids loop
  insert into public.loan_application_owners(application_id,person_id) values(result,owner_id);
  insert into public.loan_application_requirements(application_id,owner_person_id,category) values(result,owner_id,'owner_consent');
 end loop;
 insert into public.loan_application_requirements(application_id,category) values(result,'applicant_id'),(result,'property_title'),(result,'appraisal_report');
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.application.created','loan_application',result::text,p_company,jsonb_build_object('applicant',p_applicant,'owners',owner_ids,'principal',p_principal,'currency',p_currency));
 return result;
end; $$;

create function public.add_loan_application_observation(p_application uuid,p_observation text) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); company uuid; result uuid;
begin
 select company_id into company from public.loan_applications where id=p_application;
 if actor is null or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or company is null or not public.has_permission('capital.manage') then raise exception 'not authorized' using errcode='42501'; end if;
 if length(trim(p_observation)) not between 2 and 2000 then raise exception 'invalid observation' using errcode='22023'; end if;
 insert into public.loan_application_observations(application_id,author_id,observation) values(p_application,actor,trim(p_observation)) returning id into result;
 update public.loan_applications set status='review',updated_at=clock_timestamp() where id=p_application and status='assessment';
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id) values(actor,'capital.application.observed','loan_application',p_application::text,company);
 return result;
end; $$;

create function public.register_loan_application_document(p_application uuid,p_document uuid,p_category text,p_owner uuid default null) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); app public.loan_applications%rowtype; req public.loan_application_requirements%rowtype; result uuid;
begin
 select * into app from public.loan_applications where id=p_application;
 if actor is null or app.id is null or not public.has_permission('capital.manage') then raise exception 'not authorized' using errcode='42501'; end if;
 if not exists(select 1 from public.documents d where d.id=p_document and d.owner_id=actor and d.company_id=app.company_id and d.resource_type='loan_application' and d.resource_id=p_application and d.status='active') then raise exception 'private document unavailable' using errcode='42501'; end if;
 select * into req from public.loan_application_requirements where application_id=p_application and category=p_category and owner_person_id is not distinct from p_owner;
 if p_category not in ('applicant_id','property_title','appraisal_report','owner_consent','other') or (p_category='owner_consent' and req.id is null) then raise exception 'document category unavailable' using errcode='22023'; end if;
 insert into public.loan_application_documents(application_id,owner_person_id,category,document_id,required,created_by) values(p_application,p_owner,p_category,p_document,coalesce(req.required,false),actor) returning id into result;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.application.document_added','loan_application',p_application::text,app.company_id,jsonb_build_object('category',p_category,'document_id',p_document));
 return result;
end; $$;

create function public.review_loan_application_document(p_document uuid,p_status text,p_note text default null) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); app public.loan_applications%rowtype; d public.loan_application_documents%rowtype;
begin
 select * into d from public.loan_application_documents where id=p_document for update;
 select * into app from public.loan_applications where id=d.application_id;
 if actor is null or d.id is null or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_status not in ('accepted','observed') or (p_status='observed' and length(trim(coalesce(p_note,'')))<2) then raise exception 'invalid document review' using errcode='22023'; end if;
 update public.loan_application_documents set review_status=p_status,review_note=nullif(trim(p_note),''),reviewed_by=actor,reviewed_at=clock_timestamp() where id=d.id;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.application.document_reviewed','loan_application',app.id::text,app.company_id,jsonb_build_object('document_row',d.id,'status',p_status));
end; $$;

create function public.record_loan_owner_consent(p_application uuid,p_owner uuid,p_status text,p_document uuid) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); app public.loan_applications%rowtype; doc public.loan_application_documents%rowtype;
begin
 select * into app from public.loan_applications where id=p_application;
 select * into doc from public.loan_application_documents where application_id=p_application and document_id=p_document and owner_person_id=p_owner and category='owner_consent' and review_status='accepted';
 if actor is null or app.id is null or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_status not in ('approved','rejected') or doc.id is null then raise exception 'accepted owner consent evidence required' using errcode='22023'; end if;
 update public.loan_application_owners set consent_status=p_status,consent_document_id=p_document,consented_by=actor,consented_at=clock_timestamp() where application_id=p_application and person_id=p_owner;
 if not found then raise exception 'owner not in application' using errcode='22023'; end if;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.application.owner_consent_recorded','loan_application',app.id::text,app.company_id,jsonb_build_object('owner',p_owner,'status',p_status,'document_id',p_document));
end; $$;

create function public.create_loan_application_proposal(p_application uuid,p_simulation uuid) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); app public.loan_applications%rowtype; sim public.capital_simulations%rowtype; proposal uuid; next_version integer;
begin
 select * into app from public.loan_applications where id=p_application for update; select * into sim from public.capital_simulations where id=p_simulation;
 if actor is null or app.id is null or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if sim.id is null or sim.currency<>app.currency or sim.principal<>app.requested_principal or sim.created_by<>actor then raise exception 'simulation terms do not match application' using errcode='22023'; end if;
 select coalesce(max(version),0)+1 into next_version from public.loan_application_proposals where application_id=p_application;
 insert into public.loan_application_proposals(application_id,simulation_id,version,terms_snapshot,created_by)
 values(p_application,sim.id,next_version,jsonb_build_object('tariff_version_id',sim.tariff_version_id,'principal',sim.principal,'currency',sim.currency,'advisor_present',sim.advisor_present,'results',sim.results),actor) returning id into proposal;
 update public.loan_applications set status='proposal',updated_at=clock_timestamp() where id=p_application;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.application.proposal_created','loan_application',app.id::text,app.company_id,jsonb_build_object('proposal',proposal,'version',next_version));
 return proposal;
end; $$;

create function public.approve_loan_application_terms(p_proposal uuid) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); p public.loan_application_proposals%rowtype; app public.loan_applications%rowtype;
begin
 select * into p from public.loan_application_proposals where id=p_proposal for update; select * into app from public.loan_applications where id=p.application_id for update;
 if actor is null or p.id is null or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if exists(select 1 from public.loan_application_owners where application_id=app.id and consent_status<>'approved') then raise exception 'all property owners must consent' using errcode='23514'; end if;
 if exists(select 1 from public.loan_application_requirements r where r.application_id=app.id and r.required and not exists(select 1 from public.loan_application_documents d where d.application_id=app.id and d.category=r.category and d.owner_person_id is not distinct from r.owner_person_id and d.review_status='accepted')) then raise exception 'required documents are incomplete' using errcode='23514'; end if;
 if exists(select 1 from public.loan_application_documents where application_id=app.id and required and review_status<>'accepted') then raise exception 'required documents are incomplete' using errcode='23514'; end if;
 if p.status<>'proposed' or app.status<>'proposal' then raise exception 'proposal cannot be approved' using errcode='22023'; end if;
 update public.loan_application_proposals set status='approved',approved_by=actor,approved_at=clock_timestamp() where id=p.id;
 update public.loan_applications set status='approved',approved_by=actor,approved_at=clock_timestamp(),updated_at=clock_timestamp() where id=app.id;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.application.terms_approved','loan_application',app.id::text,app.company_id,jsonb_build_object('proposal',p.id,'version',p.version));
end; $$;

create function public.formalize_loan_application(p_application uuid) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); app public.loan_applications%rowtype;
begin
 select * into app from public.loan_applications where id=p_application for update;
 if actor is null or app.id is null or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if app.status<>'approved' or not exists(select 1 from public.loan_application_proposals where application_id=app.id and status='approved') then raise exception 'approved conditions required' using errcode='23514'; end if;
 if exists(select 1 from public.loan_application_owners where application_id=app.id and consent_status<>'approved') or exists(select 1 from public.loan_application_requirements r where r.application_id=app.id and r.required and not exists(select 1 from public.loan_application_documents d where d.application_id=app.id and d.category=r.category and d.owner_person_id is not distinct from r.owner_person_id and d.review_status='accepted')) then raise exception 'consent and required documents are incomplete' using errcode='23514'; end if;
 update public.loan_applications set status='formalized',updated_at=clock_timestamp() where id=app.id;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id) values(actor,'capital.application.formalized','loan_application',app.id::text,app.company_id);
end; $$;

revoke all on function public.create_loan_application(uuid,uuid,numeric,text,text,text,numeric,text,date,text,uuid[],uuid),public.add_loan_application_observation(uuid,text),public.register_loan_application_document(uuid,uuid,text,uuid),public.review_loan_application_document(uuid,text,text),public.record_loan_owner_consent(uuid,uuid,text,uuid),public.create_loan_application_proposal(uuid,uuid),public.approve_loan_application_terms(uuid),public.formalize_loan_application(uuid) from public,anon;
grant execute on function public.create_loan_application(uuid,uuid,numeric,text,text,text,numeric,text,date,text,uuid[],uuid),public.add_loan_application_observation(uuid,text),public.register_loan_application_document(uuid,uuid,text,uuid),public.review_loan_application_document(uuid,text,text),public.record_loan_owner_consent(uuid,uuid,text,uuid),public.create_loan_application_proposal(uuid,uuid),public.approve_loan_application_terms(uuid),public.formalize_loan_application(uuid) to authenticated;
