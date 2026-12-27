create or replace function public.register_loan_application_document(p_application uuid,p_object_path text,p_category text,p_owner uuid default null) returns uuid language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); app public.loan_applications%rowtype; req public.loan_application_requirements%rowtype; document_id uuid;
begin
 select * into app from public.loan_applications where id=p_application;
 if actor is null or app.id is null or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if p_object_path is null or length(p_object_path)>500 or (storage.foldername(p_object_path))[1]<>actor::text or not exists(select 1 from storage.objects where bucket_id='private-documents' and name=p_object_path) then raise exception 'private document unavailable' using errcode='42501'; end if;
 select * into req from public.loan_application_requirements where application_id=p_application and category=p_category and owner_person_id is not distinct from p_owner;
 if p_category not in ('applicant_id','property_title','appraisal_report','owner_consent','other') or (p_category='owner_consent' and req.id is null) then raise exception 'document category unavailable' using errcode='22023'; end if;
 insert into public.documents(bucket_id,object_path,owner_id,company_id,resource_type,resource_id,status)
 values('private-documents',p_object_path,actor,app.company_id,'loan_application',p_application,'active') returning id into document_id;
 insert into public.loan_application_documents(application_id,owner_person_id,category,document_id,required,created_by)
 values(p_application,p_owner,p_category,document_id,coalesce(req.required,false),actor);
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.application.document_added','loan_application',p_application::text,app.company_id,jsonb_build_object('category',p_category,'document_id',document_id));
 return document_id;
end; $$;

create function public.add_loan_application_investor(p_application uuid,p_person uuid) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); app public.loan_applications%rowtype;
begin
 select * into app from public.loan_applications where id=p_application;
 if actor is null or app.id is null or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' then raise exception 'not authorized' using errcode='42501'; end if;
 if not exists(select 1 from public.people where id=p_person and company_id=app.company_id) then raise exception 'investor outside application company' using errcode='22023'; end if;
 insert into public.loan_application_investors(application_id,person_id,created_by) values(p_application,p_person,actor) on conflict(application_id,person_id) do nothing;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.application.investor_added','loan_application',app.id::text,app.company_id,jsonb_build_object('person',p_person));
end; $$;

create or replace function public.approve_loan_application_terms(p_proposal uuid) returns void language plpgsql security definer set search_path='' as $$
declare actor uuid := (select auth.uid()); p public.loan_application_proposals%rowtype; app public.loan_applications%rowtype;
begin
 select * into p from public.loan_application_proposals where id=p_proposal for update; select * into app from public.loan_applications where id=p.application_id for update;
 if actor is null or p.id is null or not public.has_permission('capital.manage') or coalesce((select auth.jwt()->>'aal'),'aal1')<>'aal2' or p.created_by=actor then raise exception 'independent authorized owner approval required' using errcode='42501'; end if;
 if exists(select 1 from public.loan_application_owners where application_id=app.id and consent_status<>'approved') then raise exception 'all property owners must consent' using errcode='23514'; end if;
 if exists(select 1 from public.loan_application_requirements r where r.application_id=app.id and r.required and not exists(select 1 from public.loan_application_documents d where d.application_id=app.id and d.category=r.category and d.owner_person_id is not distinct from r.owner_person_id and d.review_status='accepted')) then raise exception 'required documents are incomplete' using errcode='23514'; end if;
 if p.status<>'proposed' or app.status<>'proposal' then raise exception 'proposal cannot be approved' using errcode='22023'; end if;
 update public.loan_application_proposals set status='approved',approved_by=actor,approved_at=clock_timestamp() where id=p.id;
 update public.loan_applications set status='approved',approved_by=actor,approved_at=clock_timestamp(),updated_at=clock_timestamp() where id=app.id;
 insert into public.audit_events(actor_id,action,target_type,target_id,company_id,details) values(actor,'capital.application.terms_approved','loan_application',app.id::text,app.company_id,jsonb_build_object('proposal',p.id,'version',p.version));
end; $$;

revoke all on function public.register_loan_application_document(uuid,text,text,uuid),public.add_loan_application_investor(uuid,uuid) from public,anon;
grant execute on function public.register_loan_application_document(uuid,text,text,uuid),public.add_loan_application_investor(uuid,uuid) to authenticated;
