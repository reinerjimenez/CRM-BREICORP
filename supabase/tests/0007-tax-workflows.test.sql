begin;
select plan(18);
insert into auth.users(id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at) values
 ('c1000000-0000-4000-8000-000000000001','authenticated','authenticated','tax-author@example.test','',now(),'{}','{}',now(),now()),
 ('c1000000-0000-4000-8000-000000000002','authenticated','authenticated','tax-reviewer@example.test','',now(),'{}','{}',now(),now());
insert into public.roles(id,code,name) values ('c2000000-0000-4000-8000-000000000001','tax_author','Tax author'),('c2000000-0000-4000-8000-000000000002','tax_reviewer','Tax reviewer'),('c2000000-0000-4000-8000-000000000003','tax_format_manager','Tax format manager');
insert into public.role_permissions(role_id,permission) values
 ('c2000000-0000-4000-8000-000000000001','accounting.read'),('c2000000-0000-4000-8000-000000000001','accounting.write'),
 ('c2000000-0000-4000-8000-000000000002','accounting.read'),('c2000000-0000-4000-8000-000000000002','accounting.write'),
 ('c2000000-0000-4000-8000-000000000002','identity.manage'),('c2000000-0000-4000-8000-000000000003','identity.manage');
insert into public.memberships(user_id,company_id,taxpayer_id,role_id) values
 ('c1000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','20100000004','c2000000-0000-4000-8000-000000000001'),
 ('c1000000-0000-4000-8000-000000000002','a0000000-0000-4000-8000-000000000001','20100000004','c2000000-0000-4000-8000-000000000002'),
 ('c1000000-0000-4000-8000-000000000001',null,null,'c2000000-0000-4000-8000-000000000003'),
 ('c1000000-0000-4000-8000-000000000002',null,null,'c2000000-0000-4000-8000-000000000003');
insert into public.accounting_taxpayers(id,company_id,taxpayer_id,legal_name) values ('c3000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','20100000004','Tax workflow demo');
insert into public.accounting_periods(id,taxpayer_id,starts_on,ends_on,status) values ('c4000000-0000-4000-8000-000000000001','c3000000-0000-4000-8000-000000000001','2026-01-01','2026-12-31','open');
set local role authenticated;
select set_config('request.jwt.claim.sub','c1000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"c1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select set_config('tax.regime_id',public.create_accounting_tax_regime('c3000000-0000-4000-8000-000000000001','RMT','Fictitious MYPE regime','2026-01-01',null,'Fictitious regime source')::text,true);
select ok(current_setting('tax.regime_id') <> '', 'creator registers tax regime version');
select throws_ok(format('select public.approve_accounting_tax_regime(%L::uuid)',current_setting('tax.regime_id')), '42501', 'not authorized', 'regime creator cannot approve own change');
select set_config('request.jwt.claim.sub','c1000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"c1000000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.approve_accounting_tax_regime(%L::uuid)',current_setting('tax.regime_id')), 'independent reviewer approves regime');
select is((select status from public.accounting_tax_regime_versions where id=current_setting('tax.regime_id')::uuid),'approved','approved regime is active');
select set_config('request.jwt.claim.sub','c1000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"c1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select set_config('tax.rule_id',public.save_accounting_tax_rule_in_regime('c3000000-0000-4000-8000-000000000001',current_setting('tax.regime_id')::uuid,'demo.rate','Fictitious rate','2026-01-01',null,'Fictitious rule source','{"rate":18}'::jsonb,array['rate'])::text,true);
select ok(current_setting('tax.rule_id') <> '', 'creator saves rule under approved regime');
select throws_ok(format('select public.approve_accounting_tax_rule(%L::uuid)',current_setting('tax.rule_id')), '42501', 'not authorized', 'rule creator cannot approve own change');
select set_config('request.jwt.claim.sub','c1000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"c1000000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.approve_accounting_tax_rule(%L::uuid)',current_setting('tax.rule_id')), 'independent reviewer approves complete rule');
select is((select status from public.accounting_tax_rule_versions where id=current_setting('tax.rule_id')::uuid),'approved','approved rule remains active');
select set_config('tax.paper_id',public.prepare_accounting_tax_workpaper_for_regime('c3000000-0000-4000-8000-000000000001','c4000000-0000-4000-8000-000000000001',current_setting('tax.regime_id')::uuid,'demo.rate',100)::text,true);
select is((select tax_amount from public.accounting_tax_workpapers where id=current_setting('tax.paper_id')::uuid),18.00::numeric,'workpaper calculates approved rate');
select lives_ok($$select public.record_accounting_tax_filing('c3000000-0000-4000-8000-000000000001','c4000000-0000-4000-8000-000000000001','book.demo','Manual evidence','2026-12-20 12:00+00',null,null)$$,'manual filing keeps evidence');
select is((select count(*)::integer from public.accounting_tax_filings where taxpayer_id='c3000000-0000-4000-8000-000000000001'),1,'manual filing is recorded');
select is(public.record_accounting_tax_filing('c3000000-0000-4000-8000-000000000001','c4000000-0000-4000-8000-000000000001','book.demo','Manual evidence','2026-12-20 12:00+00',null,null),(select id from public.accounting_tax_filings where taxpayer_id='c3000000-0000-4000-8000-000000000001'),'exact retry keeps same filing');
select throws_ok($$select public.record_accounting_tax_filing('c3000000-0000-4000-8000-000000000001','c4000000-0000-4000-8000-000000000001','book.demo','Different evidence','2026-12-20 12:00+00',null,null)$$,'23505','filing evidence conflicts with existing record','different evidence cannot overwrite filing');
select set_config('request.jwt.claim.sub','c1000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"c1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select set_config('tax.format_id',public.create_accounting_tax_book_format('DEMO-BOOK','v1','Fictitious format source','{"columns":["date","entry_id","memo","account","name","description","debit","credit"]}'::jsonb)::text,true);
select ok(current_setting('tax.format_id') <> '', 'format creator saves version as draft');
select throws_ok(format('select public.approve_accounting_tax_book_format(%L::uuid)',current_setting('tax.format_id')), '42501', 'format cannot be approved by creator or twice', 'format creator cannot approve own change');
select set_config('request.jwt.claim.sub','c1000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"c1000000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.approve_accounting_tax_book_format(%L::uuid)',current_setting('tax.format_id')), 'second administrator approves book format');
select is((select approved from public.accounting_tax_book_formats where id=current_setting('tax.format_id')::uuid),true,'approved format is available');
reset role;
update public.accounting_periods set status='closed',closed_at=now(),closed_by='c1000000-0000-4000-8000-000000000002' where id='c4000000-0000-4000-8000-000000000001';
set local role authenticated;
select set_config('tax.book_id',public.prepare_accounting_tax_book('c3000000-0000-4000-8000-000000000001','c4000000-0000-4000-8000-000000000001',current_setting('tax.format_id')::uuid)::text,true);
select is((select jsonb_array_length(rows) from public.accounting_tax_book_exports where id=current_setting('tax.book_id')::uuid),0,'book export uses approved format and scoped ledger rows');
select * from finish();
rollback;
