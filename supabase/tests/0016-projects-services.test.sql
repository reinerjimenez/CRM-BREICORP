begin;
select plan(18);
insert into auth.users(id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at) values
 ('fa160000-0000-4000-8000-000000000001','authenticated','authenticated','project-manager@example.test','',now(),'{}','{}',now(),now()),
 ('fa160000-0000-4000-8000-000000000002','authenticated','authenticated','project-reviewer@example.test','',now(),'{}','{}',now(),now()),
 ('fa160000-0000-4000-8000-000000000003','authenticated','authenticated','project-reader@example.test','',now(),'{}','{}',now(),now());
insert into public.roles(id,code,name) values ('fa260000-0000-4000-8000-000000000001','project_manager_test','Project manager test'),('fa260000-0000-4000-8000-000000000002','project_reviewer_test','Project reviewer test'),('fa260000-0000-4000-8000-000000000003','project_reader_test','Project reader test');
insert into public.role_permissions(role_id,permission) values
 ('fa260000-0000-4000-8000-000000000001','projects.read'),('fa260000-0000-4000-8000-000000000001','projects.manage'),('fa260000-0000-4000-8000-000000000001','services.read'),('fa260000-0000-4000-8000-000000000001','services.manage'),('fa260000-0000-4000-8000-000000000001','finance.read'),('fa260000-0000-4000-8000-000000000001','finance.write'),
 ('fa260000-0000-4000-8000-000000000002','projects.read'),('fa260000-0000-4000-8000-000000000002','projects.manage'),('fa260000-0000-4000-8000-000000000002','services.read'),('fa260000-0000-4000-8000-000000000002','services.manage'),('fa260000-0000-4000-8000-000000000002','finance.read'),('fa260000-0000-4000-8000-000000000002','finance.write'),
 ('fa260000-0000-4000-8000-000000000003','projects.read');
insert into public.memberships(user_id,role_id) values ('fa160000-0000-4000-8000-000000000001','fa260000-0000-4000-8000-000000000001'),('fa160000-0000-4000-8000-000000000002','fa260000-0000-4000-8000-000000000002'),('fa160000-0000-4000-8000-000000000003','fa260000-0000-4000-8000-000000000003');
insert into public.people(id,company_id,full_name,created_by) values ('fa360000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','Project customer','fa160000-0000-4000-8000-000000000001');
insert into public.prospects(id,company_id,person_id,owner_id,status) values ('fa460000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','fa360000-0000-4000-8000-000000000001','fa160000-0000-4000-8000-000000000001','won');
insert into public.finance_accounts(id,company_id,name,account_type,currency_code,opening_balance,current_balance,active,opening_status,fund_kind) values ('fa760000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','Project receipts','cash','PEN',0,0,true,'approved','own');
insert into public.finance_categories(id,company_id,name,flow_type,active) values ('fa860000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','Project income','income',true);
set local role authenticated;
select set_config('request.jwt.claim.sub','fa160000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"fa160000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select has_table('public','service_quotes','quotes exist');
select has_table('public','service_engagements','project and professional cases exist');
select has_table('public','service_events','case history exists');
select set_config('project.quote',public.create_service_quote('fa960000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','digital_project','fa460000-0000-4000-8000-000000000001','Customer portal','Modernize customer self-service','Design, build and deliver customer account portal.','single','[{"label":"Project start","due_on":"2027-01-15","amount":"1200.00"}]',1200,'PEN',current_date,current_date+60,'fa160000-0000-4000-8000-000000000001')::text,true);
select set_config('project.engagement',public.approve_service_quote(current_setting('project.quote')::uuid,'faA60000-0000-4000-8000-000000000001','faB60000-0000-4000-8000-000000000001')::text,true);
select is((select status from public.service_quotes where id=current_setting('project.quote')::uuid),'approved','approved quote keeps approval state');
select is((select count(*)::integer from public.service_contracts where quote_id=current_setting('project.quote')::uuid),1,'approval creates contract');
select is((select count(*)::integer from public.service_engagements where id=current_setting('project.engagement')::uuid),1,'approval creates project case');
select is((select count(*)::integer from public.service_billing_items where engagement_id=current_setting('project.engagement')::uuid),1,'approval creates billing item');
select is((select count(*)::integer from public.finance_obligations where source_type='service_billing_item' and source_id in (select id from public.service_billing_items where engagement_id=current_setting('project.engagement')::uuid)),1,'billing item links receivable obligation');
select lives_ok(format('select public.create_service_milestone(%L,%L,%L,%L,%s,%L::date)','faC60000-0000-4000-8000-000000000001',current_setting('project.engagement'),'Discovery','Requirements and acceptance criteria',60,(current_date+10)::text),'weighted milestone is recorded');
select lives_ok(format('select public.create_service_task(%L,%L,%L,%L,%L,%L,%L::timestamptz,%L)','faD60000-0000-4000-8000-000000000001',current_setting('project.engagement'),'faC60000-0000-4000-8000-000000000001','Confirm requirements','Review with customer','fa160000-0000-4000-8000-000000000001',(now()+interval '3 days')::text,'normal'),'task retains assignee and milestone');
select lives_ok($$select public.update_service_milestone('faC60000-0000-4000-8000-000000000001','completed','Customer approved discovery')$$,'milestone update appends history');
select is(public.service_engagement_progress(current_setting('project.engagement')::uuid),100::numeric,'progress is calculated from milestone weights');
select is((select count(*)::integer from public.service_events where engagement_id=current_setting('project.engagement')::uuid),4,'quote, milestone and task events are retained');
select set_config('request.jwt.claim.sub','fa160000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"fa160000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select lives_ok($$select public.create_service_deliverable('faE60000-0000-4000-8000-000000000001','faB60000-0000-4000-8000-000000000001','faC60000-0000-4000-8000-000000000001','Approved design','Design package','private://design/approved.pdf')$$,'deliverable evidence is submitted');
select set_config('request.jwt.claim.sub','fa160000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"fa160000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok($$select public.review_service_deliverable('faE60000-0000-4000-8000-000000000001','accepted','Acceptance criteria met')$$,'independent user reviews deliverable');
select is((select status from public.service_deliverables where id='faE60000-0000-4000-8000-000000000001'),'accepted','review state is retained');
select is((select count(*)::integer from public.service_events where engagement_id=current_setting('project.engagement')::uuid and event_type='deliverable.reviewed'),1,'deliverable review is in history');
select set_config('request.jwt.claim.sub','fa160000-0000-4000-8000-000000000003',true);
select set_config('request.jwt.claims','{"sub":"fa160000-0000-4000-8000-000000000003","role":"authenticated","aal":"aal2"}',true);
select throws_ok($$select public.create_service_quote('faF60000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','digital_project','fa460000-0000-4000-8000-000000000001','No write','Need','Valid enough project scope','single','[{"label":"Part","due_on":"2027-01-15","amount":"1.00"}]',1,'PEN',current_date,current_date+1,'fa160000-0000-4000-8000-000000000001')$$,'42501',null,'read-only access cannot create a quote');
select * from finish();
rollback;
