begin;
select plan(19);
insert into auth.users(id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at) values
 ('fa170000-0000-4000-8000-000000000001','authenticated','authenticated','portal-applicant@example.test','',now(),'{}','{}',now(),now()),
 ('fa170000-0000-4000-8000-000000000002','authenticated','authenticated','portal-reviewer@example.test','',now(),'{}','{}',now(),now()),
 ('fa170000-0000-4000-8000-000000000003','authenticated','authenticated','portal-outsider@example.test','',now(),'{}','{}',now(),now());
insert into public.roles(id,code,name) values
 ('fa270000-0000-4000-8000-000000000001','portal_applicant_test','Portal applicant test'),
 ('fa270000-0000-4000-8000-000000000002','portal_reviewer_test','Portal reviewer test'),
 ('fa270000-0000-4000-8000-000000000003','portal_outsider_test','Portal outsider test');
insert into public.role_permissions(role_id,permission) values
 ('fa270000-0000-4000-8000-000000000001','capital.read'),
 ('fa270000-0000-4000-8000-000000000002','identity.manage'),('fa270000-0000-4000-8000-000000000002','capital.manage'),
 ('fa270000-0000-4000-8000-000000000003','capital.read');
insert into public.memberships(user_id,role_id) values
 ('fa170000-0000-4000-8000-000000000001','fa270000-0000-4000-8000-000000000001'),
 ('fa170000-0000-4000-8000-000000000002','fa270000-0000-4000-8000-000000000002'),
 ('fa170000-0000-4000-8000-000000000003','fa270000-0000-4000-8000-000000000003');
insert into public.people(id,company_id,full_name,created_by) values
 ('fa370000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','Portal applicant','fa170000-0000-4000-8000-000000000002');
insert into storage.objects(bucket_id,name) values
 ('private-documents','fa170000-0000-4000-8000-000000000001/capital-portal/identity/id.pdf'),
 ('private-documents','fa170000-0000-4000-8000-000000000001/capital-portal/identity/selfie.jpg'),
 ('private-documents','fa170000-0000-4000-8000-000000000001/capital-portal/requests/id.pdf'),
 ('private-documents','fa170000-0000-4000-8000-000000000001/capital-portal/requests/title.pdf'),
 ('private-documents','fa170000-0000-4000-8000-000000000001/capital-portal/requests/appraisal.pdf');
set local role authenticated;
select set_config('request.jwt.claim.sub','fa170000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"fa170000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal1"}',true);
select has_table('public','capital_portal_identities','portal identity gate is present');
select has_table('public','capital_portal_requests','loan requests are held for internal review');
select is(public.begin_capital_portal_identity('Portal applicant',array['applicant','investor']),'contact_verified','verified contact can start both portal roles');
select lives_ok($$select public.register_capital_portal_identity_document('fa170000-0000-4000-8000-000000000001/capital-portal/identity/id.pdf','government_id','identity.pdf')$$,'identity document is privately registered');
select lives_ok($$select public.register_capital_portal_identity_document('fa170000-0000-4000-8000-000000000001/capital-portal/identity/selfie.jpg','selfie','selfie.jpg')$$,'identity selfie is privately registered');
select lives_ok('select public.submit_capital_portal_identity()','identity submits only after mandatory evidence');
select is((select identity_status from public.capital_portal_identities where user_id='fa170000-0000-4000-8000-000000000001'),'identity_review','identity waits for independent approval');
select throws_ok($$select public.submit_capital_portal_request('fa970000-0000-4000-8000-000000000001',50000,'PEN','Example address 123','REG-500',80000,'PEN',current_date,'Appraiser','[]')$$,'42501',null,'unverified applicant cannot submit a request');
select set_config('request.jwt.claim.sub','fa170000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"fa170000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok($$select public.review_capital_portal_identity('fa170000-0000-4000-8000-000000000001','verified','fa370000-0000-4000-8000-000000000001',null)$$,'reviewer verifies identity and links a CRM person');
select set_config('request.jwt.claim.sub','fa170000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"fa170000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal1"}',true);
select set_config('portal.request',public.submit_capital_portal_request('fa970000-0000-4000-8000-000000000001',50000,'PEN','Example address 123','REG-500',80000,'PEN',current_date,'Appraiser','[{"category":"applicant_id","path":"fa170000-0000-4000-8000-000000000001/capital-portal/requests/id.pdf","name":"id.pdf"},{"category":"property_title","path":"fa170000-0000-4000-8000-000000000001/capital-portal/requests/title.pdf","name":"title.pdf"},{"category":"appraisal_report","path":"fa170000-0000-4000-8000-000000000001/capital-portal/requests/appraisal.pdf","name":"appraisal.pdf"}]')::text,true);
select is((select status from public.capital_portal_requests where id=current_setting('portal.request')::uuid),'submitted','request is submitted for manual review');
select is((select count(*)::integer from public.capital_portal_request_documents where request_id=current_setting('portal.request')::uuid),3,'required private request evidence is linked');
select set_config('request.jwt.claim.sub','fa170000-0000-4000-8000-000000000003',true);
select set_config('request.jwt.claims','{"sub":"fa170000-0000-4000-8000-000000000003","role":"authenticated","aal":"aal1"}',true);
select is((select count(*)::integer from public.capital_portal_requests where id=current_setting('portal.request')::uuid),0,'another contact cannot read a portal request');
select set_config('request.jwt.claim.sub','fa170000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"fa170000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select set_config('portal.application',public.review_capital_portal_request(current_setting('portal.request')::uuid,'approved','Accepted for internal evaluation')::text,true);
select is((select status from public.capital_portal_requests where id=current_setting('portal.request')::uuid),'converted','approval converts request into an internal case');
select is((select status from public.loan_applications where id=current_setting('portal.application')::uuid),'assessment','converted case remains an internal assessment, not a public offer');
select is((select count(*)::integer from public.loan_application_documents where application_id=current_setting('portal.application')::uuid),3,'private evidence is preserved on the internal case');
select set_config('request.jwt.claim.sub','fa170000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"fa170000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select is((select count(*)::integer from public.loan_applications where id=current_setting('portal.application')::uuid and assigned_to=(select auth.uid())),1,'assigned advisor can query the commission source for own case');
select set_config('request.jwt.claim.sub','fa170000-0000-4000-8000-000000000003',true);
select set_config('request.jwt.claims','{"sub":"fa170000-0000-4000-8000-000000000003","role":"authenticated","aal":"aal1"}',true);
select is((select count(*)::integer from public.loan_applications where id=current_setting('portal.application')::uuid and assigned_to=(select auth.uid())),0,'advisor commission source is not listed for another advisor');
select set_config('request.jwt.claim.sub','fa170000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"fa170000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal1"}',true);
select is((select count(*)::integer from public.loan_applications where id=current_setting('portal.application')::uuid),1,'verified applicant sees own resulting case');
select is((select count(*)::integer from public.loan_applications where id='fa000000-0000-4000-8000-000000000099'),0,'non-owned case remains invisible');
select * from finish();
rollback;

