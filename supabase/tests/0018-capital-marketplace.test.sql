begin;
select plan(26);
insert into auth.users(id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at) values
 ('fa180000-0000-4000-8000-000000000001','authenticated','authenticated','market-owner@example.test','',now(),'{}','{}',now(),now()),
 ('fa180000-0000-4000-8000-000000000002','authenticated','authenticated','market-reviewer@example.test','',now(),'{}','{}',now(),now()),
 ('fa180000-0000-4000-8000-000000000003','authenticated','authenticated','market-investor@example.test','',now(),'{}','{}',now(),now()),
 ('fa180000-0000-4000-8000-000000000004','authenticated','authenticated','market-outsider@example.test','',now(),'{}','{}',now(),now());
insert into public.roles(id,code,name) values
 ('fa280000-0000-4000-8000-000000000001','market_manager_test','Marketplace manager test'),
 ('fa280000-0000-4000-8000-000000000002','market_reader_test','Marketplace reader test');
insert into public.role_permissions(role_id,permission) values
 ('fa280000-0000-4000-8000-000000000001','capital.manage'),('fa280000-0000-4000-8000-000000000001','capital.read'),
 ('fa280000-0000-4000-8000-000000000002','capital.read');
insert into public.memberships(user_id,role_id) values
 ('fa180000-0000-4000-8000-000000000001','fa280000-0000-4000-8000-000000000001'),
 ('fa180000-0000-4000-8000-000000000002','fa280000-0000-4000-8000-000000000001'),
 ('fa180000-0000-4000-8000-000000000002','fa280000-0000-4000-8000-000000000002');
insert into public.people(id,company_id,full_name,created_by) values
 ('fa380000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','Verified Market Investor','fa180000-0000-4000-8000-000000000001'),
 ('fa380000-0000-4000-8000-000000000002','a0000000-0000-4000-8000-000000000001','Other Investor','fa180000-0000-4000-8000-000000000001');
insert into public.capital_portal_identities(user_id,requested_name,requested_roles,identity_status,person_id,reviewed_by,reviewed_at) values
 ('fa180000-0000-4000-8000-000000000003','Verified Market Investor',array['investor'],'verified','fa380000-0000-4000-8000-000000000001','fa180000-0000-4000-8000-000000000002',now());
select has_table('public','capital_marketplace_control','activation control exists');
select is((select enabled from public.capital_marketplace_control where singleton),false,'marketplace starts disabled');
set local role authenticated;
select set_config('request.jwt.claim.sub','fa180000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"fa180000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select lives_ok($$select public.create_capital_opportunity('fa880000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','MKT-TEST-01','fa180000-0000-4000-8000-000000000002')$$,'manager creates an internally assigned opportunity');
select set_config('market.version',public.create_capital_opportunity_version('fa880000-0000-4000-8000-000000000001','Proyecto hipotecario de prueba','Resumen público sanitizado de una oportunidad residencial ficticia en Lima con alcance y condiciones revisables.','Lima',10000,'PEN',1000,'Divulgación ficticia sujeta a revisión interna. El interés no constituye oferta vinculante ni reserva fondos.')::text,true);
select lives_ok(format('select public.submit_capital_opportunity_version(%L::uuid)',current_setting('market.version')::uuid),'version enters legal and internal review');
select set_config('request.jwt.claim.sub','fa180000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"fa180000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.review_capital_opportunity_version(%L::uuid,%L,%L)',current_setting('market.version')::uuid,'approved','Sanitization and disclosure reviewed'),'independent reviewer approves public disclosure');
select throws_ok(format('select public.publish_capital_opportunity(%L::uuid)',current_setting('market.version')::uuid),'23514',null,'publication is blocked while marketplace is disabled');
select is(public.capital_marketplace_is_enabled(),false,'failed publication does not enable marketplace');
select set_config('request.jwt.claim.sub','fa180000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"fa180000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select lives_ok($$select public.request_capital_marketplace_activation('LEGAL-APPROVAL-TEST-01','Fixture only: legal authorization recorded for the test')$$,'activation request requires evidence and reason');
select is(public.capital_marketplace_is_enabled(),false,'activation request remains disabled pending second person');
select set_config('request.jwt.claim.sub','fa180000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"fa180000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok($$select public.review_capital_marketplace_activation(true,'Independent fixture review of activation evidence')$$,'second person approves activation');
select is(public.capital_marketplace_is_enabled(),true,'activation is enabled only after independent approval');
select lives_ok(format('select public.publish_capital_opportunity(%L::uuid)',current_setting('market.version')::uuid),'approved version publishes after activation');
select set_config('request.jwt.claim.sub','fa180000-0000-4000-8000-000000000003',true);
select set_config('request.jwt.claims','{"sub":"fa180000-0000-4000-8000-000000000003","role":"authenticated","aal":"aal1"}',true);
select is((select count(*)::integer from public.capital_opportunities where id='fa880000-0000-4000-8000-000000000001'),0,'verified investor cannot query internal opportunity rows directly');
select is((select count(*)::integer from public.capital_opportunity_versions where id=current_setting('market.version')::uuid),0,'investor cannot query internal version table directly');
select is((select count(*)::integer from public.list_capital_marketplace_listings() where version_id=current_setting('market.version')::uuid),1,'verified investor receives sanitized published fields from the API');
select set_config('market.interest',public.create_capital_opportunity_interest(current_setting('market.version')::uuid,7000,'PEN')::text,true);
select is((select count(*)::integer from public.capital_opportunity_interests where id=current_setting('market.interest')::uuid and status='interested'),1,'investor interest is stored with the published version');
select is((select count(*)::integer from public.capital_opportunity_allocations where opportunity_id='fa880000-0000-4000-8000-000000000001'),0,'interest does not create an allocation or reservation');
select is(public.create_capital_opportunity_interest(current_setting('market.version')::uuid,7000,'PEN'),current_setting('market.interest')::uuid,'identical interest retry returns the same record');
select throws_ok(format('select public.create_capital_opportunity_interest(%L::uuid,8000,%L)',current_setting('market.version')::uuid,'PEN'),'23505',null,'same version rejects a changed interest payload');
select set_config('request.jwt.claim.sub','fa180000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"fa180000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select set_config('market.allocation',public.create_capital_opportunity_allocation('fa980000-0000-4000-8000-000000000001',current_setting('market.version')::uuid,'fa380000-0000-4000-8000-000000000001',7000,'PEN','fa990000-0000-4000-8000-000000000001')::text,true);
select throws_ok(format('select public.review_capital_opportunity_allocation(%L::uuid,true,null)',current_setting('market.allocation')::uuid),'42501',null,'allocation requester cannot self-approve');
select set_config('request.jwt.claim.sub','fa180000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"fa180000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.review_capital_opportunity_allocation(%L::uuid,true,null)',current_setting('market.allocation')::uuid),'independent reviewer approves allocation within target');
select set_config('request.jwt.claim.sub','fa180000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"fa180000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select set_config('market.overflow',public.create_capital_opportunity_allocation('fa980000-0000-4000-8000-000000000002',current_setting('market.version')::uuid,'fa380000-0000-4000-8000-000000000001',4000,'PEN','fa990000-0000-4000-8000-000000000002')::text,true);
select set_config('request.jwt.claim.sub','fa180000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"fa180000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select throws_ok(format('select public.review_capital_opportunity_allocation(%L::uuid,true,null)',current_setting('market.overflow')::uuid),'23514',null,'approval cannot exceed the target after prior assignments');
select set_config('request.jwt.claim.sub','fa180000-0000-4000-8000-000000000004',true);
select set_config('request.jwt.claims','{"sub":"fa180000-0000-4000-8000-000000000004","role":"authenticated","aal":"aal1"}',true);
select is((select count(*)::integer from public.capital_opportunities where id='fa880000-0000-4000-8000-000000000001'),0,'unverified outsider cannot read published catalogue');
select set_config('request.jwt.claim.sub','fa180000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"fa180000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok($$select public.disable_capital_marketplace('Fixture completed; keep catalogue disabled')$$,'authorized manager can disable catalogue immediately');
select is(public.capital_marketplace_is_enabled(),false,'catalogue is disabled after explicit shutdown');
select is((select count(*)::integer from public.capital_opportunity_events where opportunity_id='fa880000-0000-4000-8000-000000000001'),9,'opportunity lifecycle and allocation decisions are audited');
select * from finish();
rollback;
