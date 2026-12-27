begin;
select plan(19);
insert into auth.users(id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at) values
 ('e1000000-0000-4000-8000-000000000001','authenticated','authenticated','loan-author@example.test','',now(),'{}','{}',now(),now()),
 ('e1000000-0000-4000-8000-000000000002','authenticated','authenticated','loan-reviewer@example.test','',now(),'{}','{}',now(),now());
insert into public.roles(id,code,name) values ('e2000000-0000-4000-8000-000000000001','loan_author','Loan author'),('e2000000-0000-4000-8000-000000000002','loan_reviewer','Loan reviewer');
insert into public.role_permissions(role_id,permission) values
 ('e2000000-0000-4000-8000-000000000001','capital.manage'),('e2000000-0000-4000-8000-000000000001','capital.read'),
 ('e2000000-0000-4000-8000-000000000002','capital.manage'),('e2000000-0000-4000-8000-000000000002','capital.read');
insert into public.memberships(user_id,role_id) values ('e1000000-0000-4000-8000-000000000001','e2000000-0000-4000-8000-000000000001'),('e1000000-0000-4000-8000-000000000002','e2000000-0000-4000-8000-000000000002');
insert into public.people(id,company_id,full_name,created_by) values
 ('e3000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','Applicant Demo','e1000000-0000-4000-8000-000000000001'),
 ('e3000000-0000-4000-8000-000000000002','a0000000-0000-4000-8000-000000000001','Co-owner Demo','e1000000-0000-4000-8000-000000000001'),
 ('e3000000-0000-4000-8000-000000000003','a0000000-0000-4000-8000-000000000001','Investor Demo','e1000000-0000-4000-8000-000000000001');
set local role authenticated;
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select set_config('loan.application_id',public.create_loan_application('a0000000-0000-4000-8000-000000000001','e3000000-0000-4000-8000-000000000001',50000,'PEN','123 Demo Street, Lima','PE-REG-7788',100000,'PEN','2026-06-01','Fictitious Appraiser',array['e3000000-0000-4000-8000-000000000002'::uuid],'e3000000-0000-4000-8000-000000000003')::text,true);
select ok(current_setting('loan.application_id')<>'','application and collateral are created');
select is((select count(*)::integer from public.loan_collaterals where application_id=current_setting('loan.application_id')::uuid),1,'appraisal and property registry are recorded');
select is((select count(*)::integer from public.loan_application_owners where application_id=current_setting('loan.application_id')::uuid),2,'multiple property owners are registered');
select is((select status from public.loan_applications where id=current_setting('loan.application_id')::uuid),'assessment','new application enters assessment');
select lives_ok(format('select public.add_loan_application_observation(%L::uuid,%L)',current_setting('loan.application_id'),'Check ownership documents'),'internal observation can be recorded');
select is((select status from public.loan_applications where id=current_setting('loan.application_id')::uuid),'review','observation advances case to review');
select lives_ok(format('select public.add_loan_application_investor(%L::uuid,%L::uuid)',current_setting('loan.application_id'),'e3000000-0000-4000-8000-000000000003'),'investor can be linked to case');
select is((select count(*)::integer from public.loan_application_investors where application_id=current_setting('loan.application_id')::uuid),1,'investor association is retained');
select set_config('capital.tariff_id',public.create_capital_tariff('PEN',10000,100000,'2026-01-01',null,5,4,4,2,750,0,0,0)::text,true);
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.approve_capital_tariff(%L::uuid)',current_setting('capital.tariff_id')),'reviewer activates test tariff');
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select set_config('loan.simulation_id',public.simulate_capital_tariff(50000,'PEN',true,'2026-06-01')::text,true);
select set_config('loan.proposal_id',public.create_loan_application_proposal(current_setting('loan.application_id')::uuid,current_setting('loan.simulation_id')::uuid)::text,true);
select throws_ok(format('select public.approve_loan_application_terms(%L::uuid)',current_setting('loan.proposal_id')),'42501','independent authorized owner approval required','proposal creator cannot approve own terms');
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select throws_ok(format('select public.approve_loan_application_terms(%L::uuid)',current_setting('loan.proposal_id')),'23514','all property owners must consent','terms remain blocked until each owner consents');
reset role;
insert into public.documents(id,bucket_id,object_path,owner_id,company_id,resource_type,resource_id,status) values
 ('e4000000-0000-4000-8000-000000000001','private-documents','e1000000-0000-4000-8000-000000000001/case/applicant.pdf','e1000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','loan_application',current_setting('loan.application_id')::uuid,'active'),
 ('e4000000-0000-4000-8000-000000000002','private-documents','e1000000-0000-4000-8000-000000000001/case/title.pdf','e1000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','loan_application',current_setting('loan.application_id')::uuid,'active'),
 ('e4000000-0000-4000-8000-000000000003','private-documents','e1000000-0000-4000-8000-000000000001/case/appraisal.pdf','e1000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','loan_application',current_setting('loan.application_id')::uuid,'active'),
 ('e4000000-0000-4000-8000-000000000004','private-documents','e1000000-0000-4000-8000-000000000001/case/consent-applicant.pdf','e1000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','loan_application',current_setting('loan.application_id')::uuid,'active'),
 ('e4000000-0000-4000-8000-000000000005','private-documents','e1000000-0000-4000-8000-000000000001/case/consent-coowner.pdf','e1000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','loan_application',current_setting('loan.application_id')::uuid,'active');
set local role authenticated;
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select public.register_loan_application_document(current_setting('loan.application_id')::uuid,'e4000000-0000-4000-8000-000000000001'::uuid,'applicant_id',null);
select public.register_loan_application_document(current_setting('loan.application_id')::uuid,'e4000000-0000-4000-8000-000000000002'::uuid,'property_title',null);
select public.register_loan_application_document(current_setting('loan.application_id')::uuid,'e4000000-0000-4000-8000-000000000003'::uuid,'appraisal_report',null);
select public.register_loan_application_document(current_setting('loan.application_id')::uuid,'e4000000-0000-4000-8000-000000000004'::uuid,'owner_consent','e3000000-0000-4000-8000-000000000001');
select public.register_loan_application_document(current_setting('loan.application_id')::uuid,'e4000000-0000-4000-8000-000000000005'::uuid,'owner_consent','e3000000-0000-4000-8000-000000000002');
select is((select count(*)::integer from public.loan_application_documents where application_id=current_setting('loan.application_id')::uuid and required),5,'all required private documents are linked to case');
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select is((select count(*)::integer from public.documents where resource_type='loan_application' and resource_id=current_setting('loan.application_id')::uuid),5,'Capital permission grants only this case documents without global document permission');
do $$ declare d record; begin for d in select id from public.loan_application_documents where application_id=current_setting('loan.application_id')::uuid loop perform public.review_loan_application_document(d.id,'accepted',null); end loop; end $$;
select is((select count(*)::integer from public.loan_application_documents where application_id=current_setting('loan.application_id')::uuid and review_status='accepted'),5,'reviewer accepts all mandatory evidence');
select public.record_loan_owner_consent(current_setting('loan.application_id')::uuid,'e3000000-0000-4000-8000-000000000001','approved','e4000000-0000-4000-8000-000000000004');
select public.record_loan_owner_consent(current_setting('loan.application_id')::uuid,'e3000000-0000-4000-8000-000000000002','approved','e4000000-0000-4000-8000-000000000005');
select is((select count(*)::integer from public.loan_application_owners where application_id=current_setting('loan.application_id')::uuid and consent_status='approved'),2,'every property owner has approved consent evidence');
select lives_ok(format('select public.approve_loan_application_terms(%L::uuid)',current_setting('loan.proposal_id')),'authorized independent owner approves versioned conditions');
select is((select status from public.loan_applications where id=current_setting('loan.application_id')::uuid),'approved','application transitions to approved');
select lives_ok(format('select public.formalize_loan_application(%L::uuid)',current_setting('loan.application_id')),'formalization succeeds after all gates');
select is((select status from public.loan_applications where id=current_setting('loan.application_id')::uuid),'formalized','formalized state is audited and persisted');
select * from finish();
rollback;
