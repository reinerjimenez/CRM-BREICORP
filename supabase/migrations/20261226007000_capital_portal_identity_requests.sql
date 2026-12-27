create table public.capital_portal_identities (
 user_id uuid primary key references public.profiles(id) on delete cascade,
 requested_name text not null check(length(trim(requested_name)) between 2 and 160),
 requested_roles text[] not null check(cardinality(requested_roles)>0 and requested_roles <@ array['applicant','investor']::text[]),
 identity_status text not null default 'contact_verified' check(identity_status in ('registered','contact_verified','identity_review','observed','verified','suspended')),
 person_id uuid unique references public.people(id) on delete restrict,
 review_note text, reviewed_by uuid references public.profiles(id), reviewed_at timestamptz,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 check(identity_status not in ('observed','verified','suspended') or (reviewed_by is not null and reviewed_at is not null)),
 check(identity_status<>'verified' or person_id is not null)
);
create table public.capital_portal_identity_documents (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references public.capital_portal_identities(user_id) on delete restrict,
 category text not null check(category in ('government_id','selfie','address_proof')),
 document_id uuid not null unique references public.documents(id) on delete restrict, created_at timestamptz not null default now()
);
create table public.capital_portal_identity_events (
 id bigint generated always as identity primary key, user_id uuid not null references public.capital_portal_identities(user_id) on delete restrict,
 actor_id uuid not null references public.profiles(id) on delete restrict, event_type text not null,
 details jsonb not null default '{}'::jsonb check(jsonb_typeof(details)='object'), created_at timestamptz not null default now()
);
create table public.capital_portal_requests (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references public.capital_portal_identities(user_id) on delete restrict,
 applicant_person_id uuid not null references public.people(id) on delete restrict,
 requested_principal numeric(18,2) not null check(requested_principal>0), currency text not null check(currency in ('PEN','USD')),
 property_address text not null check(length(trim(property_address)) between 5 and 300), registry_code text not null check(length(trim(registry_code)) between 3 and 100),
 appraisal_value numeric(18,2) not null check(appraisal_value>0), appraisal_currency text not null check(appraisal_currency in ('PEN','USD')),
 appraisal_date date not null, appraiser text not null check(length(trim(appraiser)) between 2 and 160),
 status text not null default 'submitted' check(status in ('submitted','observed','approved','rejected','converted')),
 review_note text, reviewed_by uuid references public.profiles(id), reviewed_at timestamptz,
 loan_application_id uuid unique references public.loan_applications(id) on delete restrict,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 check(status not in ('observed','approved','rejected','converted') or (reviewed_by is not null and reviewed_at is not null)),
 check((status='converted')=(loan_application_id is not null))
);
create table public.capital_portal_request_documents (
 id uuid primary key default gen_random_uuid(), request_id uuid not null references public.capital_portal_requests(id) on delete restrict,
 category text not null check(category in ('applicant_id','property_title','appraisal_report')),
 document_id uuid not null unique references public.documents(id) on delete restrict,
 original_name text not null check(length(trim(original_name)) between 1 and 160), unique(request_id,category)
);
create index capital_portal_requests_user_idx on public.capital_portal_requests(user_id,created_at desc);
update public.profiles p set contact_verified_at=coalesce(p.contact_verified_at,u.email_confirmed_at,u.phone_confirmed_at) from auth.users u where u.id=p.id and p.contact_verified_at is null and (u.email_confirmed_at is not null or u.phone_confirmed_at is not null);
create function public.mark_capital_portal_contact_verified() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if (new.email_confirmed_at is not null and old.email_confirmed_at is null) or (new.phone_confirmed_at is not null and old.phone_confirmed_at is null) then
  update public.profiles set contact_verified_at=coalesce(contact_verified_at,new.email_confirmed_at,new.phone_confirmed_at,clock_timestamp()),updated_at=clock_timestamp() where id=new.id;
 end if;
 return new;
end;$$;
create trigger auth_capital_contact_verified after update of email_confirmed_at,phone_confirmed_at on auth.users for each row execute function public.mark_capital_portal_contact_verified();
revoke all on function public.mark_capital_portal_contact_verified() from public,anon,authenticated;
alter table public.capital_portal_identities enable row level security;
alter table public.capital_portal_identity_documents enable row level security;
alter table public.capital_portal_identity_events enable row level security;
alter table public.capital_portal_requests enable row level security;
alter table public.capital_portal_request_documents enable row level security;
revoke all on public.capital_portal_identities,public.capital_portal_identity_documents,public.capital_portal_identity_events,public.capital_portal_requests,public.capital_portal_request_documents from public,anon,authenticated;
grant select on public.capital_portal_identities,public.capital_portal_identity_documents,public.capital_portal_identity_events,public.capital_portal_requests,public.capital_portal_request_documents to authenticated;
create policy capital_portal_identity_read on public.capital_portal_identities for select to authenticated using(user_id=(select auth.uid()) or public.has_permission('identity.manage'));
create policy capital_portal_identity_documents_read on public.capital_portal_identity_documents for select to authenticated using(user_id=(select auth.uid()) or public.has_permission('identity.manage'));
create policy capital_portal_identity_events_read on public.capital_portal_identity_events for select to authenticated using(user_id=(select auth.uid()) or public.has_permission('identity.manage'));
create policy capital_portal_requests_read on public.capital_portal_requests for select to authenticated using(user_id=(select auth.uid()) or public.has_permission('capital.manage'));
create policy capital_portal_request_documents_read on public.capital_portal_request_documents for select to authenticated using(exists(select 1 from public.capital_portal_requests r where r.id=request_id and (r.user_id=(select auth.uid()) or public.has_permission('capital.manage'))));
create policy capital_portal_identity_files_read on public.documents for select to authenticated using(status='active' and ((resource_type='capital_portal_identity' and (owner_id=(select auth.uid()) or public.has_permission('identity.manage'))) or (resource_type='capital_portal_request' and public.has_permission('capital.manage'))));
create policy capital_portal_files_read on storage.objects for select to authenticated using(bucket_id='private-documents' and exists(select 1 from public.documents d where d.bucket_id=storage.objects.bucket_id and d.object_path=storage.objects.name and d.status='active' and ((d.resource_type='capital_portal_identity' and public.has_permission('identity.manage')) or (d.resource_type='capital_portal_request' and public.has_permission('capital.manage')))));

create function public.begin_capital_portal_identity(p_name text,p_roles text[]) returns text language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); current_status text;
begin
 if actor is null or not exists(select 1 from public.profiles where id=actor and account_status='active' and contact_verified_at is not null) then raise exception 'verified active contact required' using errcode='42501'; end if;
 if length(trim(p_name)) not between 2 and 160 or cardinality(p_roles)=0 or not (p_roles <@ array['applicant','investor']::text[]) then raise exception 'invalid portal identity' using errcode='22023'; end if;
 insert into public.capital_portal_identities(user_id,requested_name,requested_roles) values(actor,trim(p_name),p_roles)
 on conflict(user_id) do update set requested_name=excluded.requested_name,requested_roles=excluded.requested_roles,updated_at=clock_timestamp()
 returning identity_status into current_status;
 insert into public.capital_portal_identity_events(user_id,actor_id,event_type,details) values(actor,actor,'identity.started',jsonb_build_object('roles',p_roles));
 return current_status;
end;$$;
revoke all on function public.begin_capital_portal_identity(text,text[]) from public,anon;
grant execute on function public.begin_capital_portal_identity(text,text[]) to authenticated;

create function public.register_capital_portal_identity_document(p_path text,p_category text,p_name text) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); document_id uuid;
begin
 if actor is null or not exists(select 1 from public.capital_portal_identities where user_id=actor and identity_status in ('contact_verified','observed')) then raise exception 'identity upload unavailable' using errcode='42501'; end if;
 if p_category not in ('government_id','selfie','address_proof') or length(trim(p_name)) not between 1 and 160 or length(p_path)>500 or (storage.foldername(p_path))[1]<>actor::text or not exists(select 1 from storage.objects where bucket_id='private-documents' and name=p_path) then raise exception 'private identity file unavailable' using errcode='22023'; end if;
 insert into public.documents(bucket_id,object_path,owner_id,resource_type,resource_id,status) values('private-documents',p_path,actor,'capital_portal_identity',actor,'active') returning id into document_id;
 insert into public.capital_portal_identity_documents(user_id,category,document_id) values(actor,p_category,document_id);
 insert into public.capital_portal_identity_events(user_id,actor_id,event_type,details) values(actor,actor,'identity.document_added',jsonb_build_object('category',p_category,'document_id',document_id,'name',trim(p_name)));
 return document_id;
end;$$;
revoke all on function public.register_capital_portal_identity_document(text,text,text) from public,anon;
grant execute on function public.register_capital_portal_identity_document(text,text,text) to authenticated;

create function public.submit_capital_portal_identity() returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); current_status text;
begin
 select identity_status into current_status from public.capital_portal_identities where user_id=actor for update;
 if actor is null or current_status not in ('contact_verified','observed') or not exists(select 1 from public.capital_portal_identity_documents where user_id=actor and category='government_id') or not exists(select 1 from public.capital_portal_identity_documents where user_id=actor and category='selfie') then raise exception 'identity evidence incomplete' using errcode='23514'; end if;
 update public.capital_portal_identities set identity_status='identity_review',review_note=null,reviewed_by=null,reviewed_at=null,updated_at=clock_timestamp() where user_id=actor;
 insert into public.capital_portal_identity_events(user_id,actor_id,event_type) values(actor,actor,'identity.submitted');
end;$$;
revoke all on function public.submit_capital_portal_identity() from public,anon;
grant execute on function public.submit_capital_portal_identity() to authenticated;

create function public.review_capital_portal_identity(p_user uuid,p_status text,p_person uuid,p_note text default null) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); i public.capital_portal_identities%rowtype;
begin
 select * into i from public.capital_portal_identities where user_id=p_user for update;
 if actor is null or not public.has_permission('identity.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or i.user_id is null or i.identity_status<>'identity_review' or actor=p_user then raise exception 'independent identity reviewer required' using errcode='42501'; end if;
 if p_status not in ('verified','observed','suspended') or (p_status='verified' and (p_person is null or not exists(select 1 from public.people where id=p_person))) or (p_status<>'verified' and p_person is not null) or (p_status='observed' and length(trim(coalesce(p_note,'')))<3) then raise exception 'invalid identity decision' using errcode='22023'; end if;
 update public.capital_portal_identities set identity_status=p_status,person_id=coalesce(p_person,person_id),review_note=nullif(trim(p_note),''),reviewed_by=actor,reviewed_at=clock_timestamp(),updated_at=clock_timestamp() where user_id=p_user;
 insert into public.capital_portal_identity_events(user_id,actor_id,event_type,details) values(p_user,actor,'identity.'||p_status,jsonb_build_object('person_id',p_person,'note',nullif(trim(p_note),'')));
 insert into public.audit_events(actor_id,action,target_type,target_id,details) values(actor,'capital.portal_identity.'||p_status,'capital_portal_identity',p_user::text,jsonb_build_object('person_id',p_person));
end;$$;
revoke all on function public.review_capital_portal_identity(uuid,text,uuid,text) from public,anon;
grant execute on function public.review_capital_portal_identity(uuid,text,uuid,text) to authenticated;

create function public.submit_capital_portal_request(p_id uuid,p_principal numeric,p_currency text,p_address text,p_registry text,p_appraisal numeric,p_appraisal_currency text,p_appraisal_date date,p_appraiser text,p_documents jsonb) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); i public.capital_portal_identities%rowtype; item jsonb; category text; path text; original text; document_id uuid;
begin
 select * into i from public.capital_portal_identities where user_id=actor and identity_status='verified' and 'applicant'=any(requested_roles);
 if actor is null or i.person_id is null or p_id is null then raise exception 'verified applicant identity required' using errcode='42501'; end if;
 if p_principal is null or p_principal<=0 or p_principal<>round(p_principal,2) or p_currency not in ('PEN','USD') or length(trim(p_address)) not between 5 and 300 or length(trim(p_registry)) not between 3 and 100 or p_appraisal is null or p_appraisal<=0 or p_appraisal_currency not in ('PEN','USD') or p_appraisal_date is null or length(trim(p_appraiser)) not between 2 and 160 or jsonb_typeof(p_documents)<>'array' or jsonb_array_length(p_documents)<>3 then raise exception 'invalid application request' using errcode='22023'; end if;
 if (select count(distinct value->>'category') from jsonb_array_elements(p_documents))<>3 or exists(select 1 from jsonb_array_elements(p_documents) x where x->>'category' not in ('applicant_id','property_title','appraisal_report')) then raise exception 'required application evidence missing' using errcode='23514'; end if;
 insert into public.capital_portal_requests(id,user_id,applicant_person_id,requested_principal,currency,property_address,registry_code,appraisal_value,appraisal_currency,appraisal_date,appraiser)
 values(p_id,actor,i.person_id,p_principal,p_currency,trim(p_address),trim(p_registry),p_appraisal,p_appraisal_currency,p_appraisal_date,trim(p_appraiser));
 for item in select value from jsonb_array_elements(p_documents) loop
  category:=item->>'category'; path:=item->>'path'; original:=left(regexp_replace(coalesce(item->>'name','evidence'),'[\\/[:cntrl:]]','','g'),160);
  if (storage.foldername(path))[1]<>actor::text or length(path)>500 or not exists(select 1 from storage.objects where bucket_id='private-documents' and name=path) then raise exception 'private request evidence unavailable' using errcode='42501'; end if;
  insert into public.documents(bucket_id,object_path,owner_id,resource_type,resource_id,status) values('private-documents',path,actor,'capital_portal_request',p_id,'active') returning id into document_id;
  insert into public.capital_portal_request_documents(request_id,category,document_id,original_name) values(p_id,category,document_id,coalesce(nullif(trim(original),''),'evidence'));
 end loop;
 insert into public.audit_events(actor_id,action,target_type,target_id,details) values(actor,'capital.portal_request.submitted','capital_portal_request',p_id::text,jsonb_build_object('principal',p_principal,'currency',p_currency));
 return p_id;
end;$$;
revoke all on function public.submit_capital_portal_request(uuid,numeric,text,text,text,numeric,text,date,text,jsonb) from public,anon;
grant execute on function public.submit_capital_portal_request(uuid,numeric,text,text,text,numeric,text,date,text,jsonb) to authenticated;

create function public.review_capital_portal_request(p_request uuid,p_status text,p_note text) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid:=(select auth.uid()); r public.capital_portal_requests%rowtype; app_id uuid; doc record; company uuid;
begin
 select * into r from public.capital_portal_requests where id=p_request for update;
 if actor is null or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or r.id is null or r.status not in ('submitted','observed') or actor=r.user_id then raise exception 'authorized independent request reviewer required' using errcode='42501'; end if;
 if p_status not in ('observed','rejected','approved') or (p_status in ('observed','rejected') and length(trim(coalesce(p_note,'')))<3) then raise exception 'invalid request decision' using errcode='22023'; end if;
 if p_status<>'approved' then
  update public.capital_portal_requests set status=p_status,review_note=nullif(trim(p_note),''),reviewed_by=actor,reviewed_at=clock_timestamp(),updated_at=clock_timestamp() where id=r.id;
  insert into public.audit_events(actor_id,action,target_type,target_id,details) values(actor,'capital.portal_request.'||p_status,'capital_portal_request',r.id::text,jsonb_build_object('note',p_note)); return null;
 end if;
 select company_id into company from public.people where id=r.applicant_person_id;
 app_id:=public.create_loan_application(company,r.applicant_person_id,r.requested_principal,r.currency,r.property_address,r.registry_code,r.appraisal_value,r.appraisal_currency,r.appraisal_date,r.appraiser,array[r.applicant_person_id],null);
 for doc in select d.id,d.category,d.document_id from public.capital_portal_request_documents d where d.request_id=r.id loop
  update public.documents set company_id=company,resource_type='loan_application',resource_id=app_id where id=doc.document_id;
  insert into public.loan_application_documents(application_id,owner_person_id,category,document_id,required,created_by) values(app_id,r.applicant_person_id,doc.category,doc.document_id,true,actor);
 end loop;
 update public.capital_portal_requests set status='converted',review_note=nullif(trim(p_note),''),reviewed_by=actor,reviewed_at=clock_timestamp(),loan_application_id=app_id,updated_at=clock_timestamp() where id=r.id;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.portal_request.converted','capital_portal_request',r.id::text,company,jsonb_build_object('loan_application_id',app_id));
 return app_id;
end;$$;
revoke all on function public.review_capital_portal_request(uuid,text,text) from public,anon;
grant execute on function public.review_capital_portal_request(uuid,text,text) to authenticated;

create or replace function public.has_assigned_capital_work() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.memberships m join public.role_permissions rp on rp.role_id=m.role_id and rp.permission='capital.read' join public.loan_applications a on a.id=m.resource_id and m.resource_type='loan_application' where m.user_id=(select auth.uid()) and m.status='active' and a.status not in ('rejected','cancelled'));
$$;
revoke all on function public.has_assigned_capital_work() from public,anon;
grant execute on function public.has_assigned_capital_work() to authenticated;

create or replace function public.list_capital_identity_people() returns table(person_id uuid,full_name text,company_name text) language sql stable security definer set search_path='' as $$
 select p.id,p.full_name,c.name from public.people p join public.companies c on c.id=p.company_id where public.has_permission('identity.manage') order by p.full_name limit 2000;
$$;
revoke all on function public.list_capital_identity_people() from public,anon;
grant execute on function public.list_capital_identity_people() to authenticated;

create or replace function public.portal_person_is_verified(p_person uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.capital_portal_identities i where i.user_id=(select auth.uid()) and i.person_id=p_person and i.identity_status='verified');
$$;
revoke all on function public.portal_person_is_verified(uuid) from public,anon;
grant execute on function public.portal_person_is_verified(uuid) to authenticated;

drop policy loan_applications_read on public.loan_applications;
create policy loan_applications_read on public.loan_applications for select to authenticated using(public.has_permission('capital.read',company_id,null,'loan_application',id) or public.has_permission('capital.manage') or (status not in ('rejected','cancelled') and public.portal_person_is_verified(applicant_person_id)));
drop policy loan_collaterals_read on public.loan_collaterals;
create policy loan_collaterals_read on public.loan_collaterals for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage') or (a.status not in ('rejected','cancelled') and public.portal_person_is_verified(a.applicant_person_id)))));
drop policy loan_owners_read on public.loan_application_owners;
create policy loan_owners_read on public.loan_application_owners for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage') or (a.status not in ('rejected','cancelled') and public.portal_person_is_verified(a.applicant_person_id)))));
drop policy loan_documents_read on public.loan_application_documents;
create policy loan_documents_read on public.loan_application_documents for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage') or (a.status not in ('rejected','cancelled') and public.portal_person_is_verified(a.applicant_person_id)))));
drop policy loan_requirements_read on public.loan_application_requirements;
create policy loan_requirements_read on public.loan_application_requirements for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage') or (a.status not in ('rejected','cancelled') and public.portal_person_is_verified(a.applicant_person_id)))));
drop policy loan_proposals_read on public.loan_application_proposals;
create policy loan_proposals_read on public.loan_application_proposals for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage') or (a.status in ('proposal','approved','formalization','formalized') and public.portal_person_is_verified(a.applicant_person_id)))));
drop policy loan_contracts_read on public.loan_contracts;
create policy loan_contracts_read on public.loan_contracts for select to authenticated using(exists(select 1 from public.loan_applications a where a.id=application_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage') or (loan_contracts.status='active' and public.portal_person_is_verified(a.applicant_person_id)))) or exists(select 1 from public.loan_contract_investors i where i.contract_id=id and public.portal_person_is_verified(i.person_id) and loan_contracts.status='active'));
drop policy loan_contract_investors_read on public.loan_contract_investors;
create policy loan_contract_investors_read on public.loan_contract_investors for select to authenticated using(public.portal_person_is_verified(person_id) or exists(select 1 from public.loan_contracts c join public.loan_applications a on a.id=c.application_id where c.id=contract_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
drop policy loan_schedule_read on public.loan_schedule;
create policy loan_schedule_read on public.loan_schedule for select to authenticated using(exists(select 1 from public.loan_contracts c join public.loan_applications a on a.id=c.application_id where c.id=contract_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage') or (c.status='active' and (public.portal_person_is_verified(a.applicant_person_id) or exists(select 1 from public.loan_contract_investors i where i.contract_id=c.id and public.portal_person_is_verified(i.person_id)))))));
drop policy loan_schedule_rights_read on public.loan_schedule_investor_rights;
create policy loan_schedule_rights_read on public.loan_schedule_investor_rights for select to authenticated using(public.portal_person_is_verified(person_id) or exists(select 1 from public.loan_schedule s join public.loan_contracts c on c.id=s.contract_id join public.loan_applications a on a.id=c.application_id where s.id=schedule_id and (public.has_permission('capital.read',a.company_id,null,'loan_application',a.id) or public.has_permission('capital.manage'))));
drop policy loan_cash_events_read on public.loan_cash_events;
create policy loan_cash_events_read on public.loan_cash_events for select to authenticated using(public.has_permission('capital.read',company_id) or public.has_permission('capital.manage') or (event_type='borrower_collection' and exists(select 1 from public.loan_contracts c join public.loan_applications a on a.id=c.application_id where c.id=contract_id and c.status='active' and public.portal_person_is_verified(a.applicant_person_id))) or (person_id is not null and public.portal_person_is_verified(person_id)));
drop policy loan_cash_event_rights_read on public.loan_cash_event_rights;
create policy loan_cash_event_rights_read on public.loan_cash_event_rights for select to authenticated using(public.has_permission('capital.manage') or public.has_permission('capital.read') or public.portal_person_is_verified(person_id));

