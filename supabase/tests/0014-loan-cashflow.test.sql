begin;
select plan(40);
insert into auth.users(id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at) values
 ('e1000000-0000-4000-8000-000000000001','authenticated','authenticated','cash-author@example.test','',now(),'{}','{}',now(),now()),
 ('e1000000-0000-4000-8000-000000000002','authenticated','authenticated','cash-reviewer@example.test','',now(),'{}','{}',now(),now());
insert into public.roles(id,code,name) values ('e2000000-0000-4000-8000-000000000001','loan_cash_author','Loan cash author'),('e2000000-0000-4000-8000-000000000002','loan_cash_reviewer','Loan cash reviewer');
insert into public.role_permissions(role_id,permission) values
 ('e2000000-0000-4000-8000-000000000001','capital.manage'),('e2000000-0000-4000-8000-000000000001','capital.read'),('e2000000-0000-4000-8000-000000000001','finance.write'),('e2000000-0000-4000-8000-000000000001','finance.read'),
 ('e2000000-0000-4000-8000-000000000002','capital.manage'),('e2000000-0000-4000-8000-000000000002','capital.read'),('e2000000-0000-4000-8000-000000000002','finance.write'),('e2000000-0000-4000-8000-000000000002','finance.read');
insert into public.memberships(user_id,role_id) values ('e1000000-0000-4000-8000-000000000001','e2000000-0000-4000-8000-000000000001'),('e1000000-0000-4000-8000-000000000002','e2000000-0000-4000-8000-000000000002');
insert into public.people(id,company_id,full_name,created_by) values
 ('e3000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','Borrower Cash','e1000000-0000-4000-8000-000000000001'),
 ('e3000000-0000-4000-8000-000000000002','a0000000-0000-4000-8000-000000000001','Investor Cash A','e1000000-0000-4000-8000-000000000001'),
 ('e3000000-0000-4000-8000-000000000003','a0000000-0000-4000-8000-000000000001','Investor Cash B','e1000000-0000-4000-8000-000000000001');
insert into public.capital_tariff_versions(id,currency,minimum_principal,maximum_principal,valid_from,valid_until,borrower_monthly_rate,investor_monthly_rate,placement_fee_rate,advisor_commission_rate,notary_fee,status,created_by,approved_by,approved_at)
 values('e4000000-0000-4000-8000-000000000001','PEN',10000,100000,'2026-01-01','2026-12-31',5,4,4,2,750,'approved','e1000000-0000-4000-8000-000000000001','e1000000-0000-4000-8000-000000000002',now());
insert into public.capital_simulations(id,tariff_version_id,principal,currency,advisor_present,results,created_by)
 values('e5000000-0000-4000-8000-000000000001','e4000000-0000-4000-8000-000000000001',50000,'PEN',true,'{"principal":50000,"currency":"PEN","monthly_interest":2500,"investor_interest":2000,"company_interest":500,"late_fee_rate":2,"prepayment_fee_rate":1,"extension_fee_rate":3}','e1000000-0000-4000-8000-000000000001');
insert into public.loan_applications(id,company_id,applicant_person_id,assigned_to,requested_principal,currency,status,created_by,approved_by,approved_at)
 values('e6000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','e3000000-0000-4000-8000-000000000001','e1000000-0000-4000-8000-000000000001',50000,'PEN','formalized','e1000000-0000-4000-8000-000000000001','e1000000-0000-4000-8000-000000000002',now());
insert into public.loan_application_investors(application_id,person_id,created_by) values
 ('e6000000-0000-4000-8000-000000000001','e3000000-0000-4000-8000-000000000002','e1000000-0000-4000-8000-000000000001'),
 ('e6000000-0000-4000-8000-000000000001','e3000000-0000-4000-8000-000000000003','e1000000-0000-4000-8000-000000000001');
insert into public.loan_application_proposals(id,application_id,simulation_id,version,terms_snapshot,status,created_by,approved_by,approved_at)
 values('e7000000-0000-4000-8000-000000000001','e6000000-0000-4000-8000-000000000001','e5000000-0000-4000-8000-000000000001',1,'{"tariff_version_id":"e4000000-0000-4000-8000-000000000001","principal":50000,"currency":"PEN","results":{"monthly_interest":2500,"investor_interest":2000,"company_interest":500,"late_fee_rate":2,"prepayment_fee_rate":1,"extension_fee_rate":3}}','approved','e1000000-0000-4000-8000-000000000001','e1000000-0000-4000-8000-000000000002',now());
insert into public.finance_accounts(id,company_id,name,account_type,currency_code,opening_balance,current_balance,active,opening_status,fund_kind)
 values('e8000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','Loan cash PEN','cash','PEN',50000,50000,true,'approved','own');
insert into public.finance_categories(id,company_id,name,flow_type,active)
 values('e9000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','Loan cash events','both',true);
set local role authenticated;
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select set_config('cash.contract',public.create_loan_contract('e6000000-0000-4000-8000-000000000001','e7000000-0000-4000-8000-000000000001',12)::text,true);
select lives_ok(format('select public.add_loan_contract_investor(%L::uuid,%L::uuid,30000,4)',current_setting('cash.contract'),'e3000000-0000-4000-8000-000000000002'),'investor A funding');
select lives_ok(format('select public.add_loan_contract_investor(%L::uuid,%L::uuid,20000,4)',current_setting('cash.contract'),'e3000000-0000-4000-8000-000000000003'),'investor B funding');
select set_config('cash.evidence',public.record_loan_disbursement_evidence(current_setting('cash.contract')::uuid,50000,'2026-06-01','receipt cash test',null)::text,true);
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.review_loan_disbursement(%L::uuid,%L,null)',current_setting('cash.evidence'),'verified'),'independent disbursement check');
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.activate_loan_contract(%L::uuid,%L::date)',current_setting('cash.contract'),'2026-07-01'),'contract activation creates obligations');
select is((select count(*)::integer from public.loan_schedule_obligations so join public.loan_schedule s on s.id=so.schedule_id where s.contract_id=current_setting('cash.contract')::uuid),12,'each installment has one receivable obligation');
select set_config('cash.first_schedule',(select id::text from public.loan_schedule where contract_id=current_setting('cash.contract')::uuid and period_number=1),true);
select lives_ok(format('select public.record_loan_cash_event(%L,%L,%L,%L,%L,%L,%L,null,null,1000,%L,now())','e0000000-0000-4000-8000-000000000001',current_setting('cash.contract'),current_setting('cash.first_schedule'),'interest_advance','e8000000-0000-4000-8000-000000000001','e9000000-0000-4000-8000-000000000001','e3000000-0000-4000-8000-000000000002','investor advance 1'),'interest advance uses an own-funds expense');
select is((select pending_amount from public.finance_obligation_balances where id=(select obligation_id from public.loan_cash_event_recovery_obligations where event_id='e0000000-0000-4000-8000-000000000001')),'1000.00','unrecovered interest advance is tracked as a receivable');
select lives_ok(format('select public.record_loan_cash_event(%L,%L,%L,%L,%L,%L,null,2500,0,null,%L,%L::timestamptz)','e0000000-0000-4000-8000-000000000002',current_setting('cash.contract'),current_setting('cash.first_schedule'),'borrower_collection','e8000000-0000-4000-8000-000000000001','e9000000-0000-4000-8000-000000000001','borrower receipt 1','2026-07-01 17:00:00+00'),'borrower interest collection is recorded');
select is((select amount from public.finance_operations where id=(select finance_operation_id from public.loan_cash_events where id='e0000000-0000-4000-8000-000000000002')),2500.00::numeric,'one borrower receipt creates one S/ 2 500 cash movement');
select is((select investor_interest from public.loan_cash_events where id='e0000000-0000-4000-8000-000000000002'),2000.00::numeric,'receipt allocates S/ 2 000 investor rights');
select is((select company_interest from public.loan_cash_events where id='e0000000-0000-4000-8000-000000000002'),500.00::numeric,'receipt keeps S/ 500 as company interest');
select is((select interest_amount from public.loan_cash_event_rights where event_id='e0000000-0000-4000-8000-000000000002' and person_id='e3000000-0000-4000-8000-000000000002'),1200.00::numeric,'investor A receives S/ 1 200 rights');
select is((select interest_amount from public.loan_cash_event_rights where event_id='e0000000-0000-4000-8000-000000000002' and person_id='e3000000-0000-4000-8000-000000000003'),800.00::numeric,'investor B receives S/ 800 rights');
select is((select count(*)::integer from public.finance_operations where company_id='a0000000-0000-4000-8000-000000000001' and idempotency_key in ('e0000000-0000-4000-8000-000000000001','e0000000-0000-4000-8000-000000000002')),2,'idempotent event keys do not create extra cash operations');
select is((select count(*)::integer from public.loan_advance_recoveries where collection_event_id='e0000000-0000-4000-8000-000000000002'),1,'borrower receipt recovers prior interest advance without another cash receipt');
select is((select pending_amount from public.finance_obligation_balances where id=(select obligation_id from public.loan_cash_event_recovery_obligations where event_id='e0000000-0000-4000-8000-000000000001')),'0.00','the same borrower receipt clears the advance receivable');
select is((select pending_amount from public.finance_obligation_balances where id=(select obligation_id from public.loan_schedule_obligations where schedule_id=current_setting('cash.first_schedule')::uuid)),'0.00','receipt settles the installment receivable once');
select lives_ok(format('select public.record_loan_cash_event(%L,%L,%L,%L,%L,%L,%L,null,null,200,%L,now())','e0000000-0000-4000-8000-000000000003',current_setting('cash.contract'),current_setting('cash.first_schedule'),'investor_interest_settlement','e8000000-0000-4000-8000-000000000001','e9000000-0000-4000-8000-000000000001','e3000000-0000-4000-8000-000000000002','investor settlement A'),'only unadvanced collected rights can be paid again');
select throws_ok(format('select public.record_loan_cash_event(%L,%L,%L,%L,%L,%L,%L,null,null,1,%L,now())','e0000000-0000-4000-8000-000000000004',current_setting('cash.contract'),current_setting('cash.first_schedule'),'investor_interest_settlement','e8000000-0000-4000-8000-000000000001','e9000000-0000-4000-8000-000000000001','e3000000-0000-4000-8000-000000000002','over settlement A'),'22003',null,'rejects paying an already advanced investor right');
select lives_ok(format('select public.record_loan_cash_event(%L,%L,%L,%L,%L,%L,%L,null,null,800,%L,now())','e0000000-0000-4000-8000-000000000005',current_setting('cash.contract'),current_setting('cash.first_schedule'),'investor_interest_settlement','e8000000-0000-4000-8000-000000000001','e9000000-0000-4000-8000-000000000001','e3000000-0000-4000-8000-000000000003','investor settlement B'),'investor B settlement posts the S/ 800 entitlement');
select set_config('cash.last_schedule',(select id::text from public.loan_schedule where contract_id=current_setting('cash.contract')::uuid and period_number=12),true);
select throws_ok(format('select public.record_loan_cash_event(%L,%L,%L,%L,%L,%L,%L,null,null,10000,%L,now())','e0000000-0000-4000-8000-000000000006',current_setting('cash.contract'),current_setting('cash.last_schedule'),'principal_advance','e8000000-0000-4000-8000-000000000001','e9000000-0000-4000-8000-000000000001','e3000000-0000-4000-8000-000000000002','principal advance lacking coverage'),'23514',null,'principal advance without approved contractual coverage is blocked');
select set_config('cash.coverage',public.request_loan_principal_coverage('e0000000-0000-4000-8000-000000000007',current_setting('cash.contract')::uuid,current_setting('cash.last_schedule')::uuid,10000,'approved agreement REF-01')::text,true);
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.review_loan_principal_coverage(%L,%L,null)',current_setting('cash.coverage'),'approved'),'second person approves principal coverage');
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.record_loan_cash_event(%L,%L,%L,%L,%L,%L,%L,null,null,10000,%L,now())','e0000000-0000-4000-8000-000000000008',current_setting('cash.contract'),current_setting('cash.last_schedule'),'principal_advance','e8000000-0000-4000-8000-000000000001','e9000000-0000-4000-8000-000000000001','e3000000-0000-4000-8000-000000000002','covered principal advance'),'approved coverage permits a bounded principal advance');
select is((select count(*)::integer from public.loan_cash_events where event_type='principal_advance' and schedule_id=current_setting('cash.last_schedule')::uuid),1,'principal advance is recorded against one scheduled investor right');
select set_config('cash.third_schedule',(select id::text from public.loan_schedule where contract_id=current_setting('cash.contract')::uuid and period_number=3),true);
select lives_ok(format('select public.request_loan_schedule_extension(%L,%L,%L::date,%L)','e0000000-0000-4000-8000-000000000011',current_setting('cash.third_schedule'),'2026-09-15','extension agreement 01'),'extension uses the frozen tariff policy');
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.review_loan_schedule_extension(%L,%L,null)','e0000000-0000-4000-8000-000000000011','approved'),'extension requires independent approval');
select is((select requested_due_date from public.loan_schedule_extensions where id='e0000000-0000-4000-8000-000000000011' and status='approved'),'2026-09-15'::date,'approved extension advances the effective due date');
select is((select fee_amount from public.loan_schedule_policy_charges where extension_id='e0000000-0000-4000-8000-000000000011'),75.00::numeric,'extension fee uses the snapshotted three percent policy');
select set_config('request.jwt.claim.sub','e1000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"e1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.record_loan_cash_event(%L,%L,%L,%L,%L,%L,null,2500,0,null,%L,%L::timestamptz)','e0000000-0000-4000-8000-000000000012',current_setting('cash.contract'),current_setting('cash.third_schedule'),'borrower_collection','e8000000-0000-4000-8000-000000000001','e9000000-0000-4000-8000-000000000001','late after approved extension','2026-09-20 17:00:00+00'),'late interest collection applies the frozen mora and extension fees');
select is((select amount from public.finance_operations where id=(select finance_operation_id from public.loan_cash_events where id='e0000000-0000-4000-8000-000000000012')),2625.00::numeric,'one late receipt includes S/ 2 500 interest and S/ 125 policy fees');
select is((select borrower_fee from public.loan_cash_events where id='e0000000-0000-4000-8000-000000000012'),125.00::numeric,'late charge and extension charge are itemized');
select is((select company_interest from public.loan_cash_events where id='e0000000-0000-4000-8000-000000000012'),625.00::numeric,'policy fees are assigned to Breicorp revenue');
select is((select pending_amount from public.finance_obligation_balances where id=(select obligation_id from public.loan_schedule_obligations where schedule_id=current_setting('cash.third_schedule')::uuid)),'0.00','receipt settles schedule and versioned fees together');
select lives_ok(format('select public.record_loan_cash_event(%L,%L,%L,%L,%L,%L,null,0,10000,null,%L,%L::timestamptz)','e0000000-0000-4000-8000-000000000013',current_setting('cash.contract'),current_setting('cash.last_schedule'),'borrower_collection','e8000000-0000-4000-8000-000000000001','e9000000-0000-4000-8000-000000000001','early principal 10k','2026-12-01 17:00:00+00'),'early principal receipt applies the frozen prepayment rate');
select is((select amount from public.finance_operations where id=(select finance_operation_id from public.loan_cash_events where id='e0000000-0000-4000-8000-000000000013')),10100.00::numeric,'early receipt creates one operation with S/ 100 prepayment fee');
select is((select borrower_fee from public.loan_cash_events where id='e0000000-0000-4000-8000-000000000013'),100.00::numeric,'prepayment fee is separately itemized');
select set_config('cash.second_schedule',(select id::text from public.loan_schedule where contract_id=current_setting('cash.contract')::uuid and period_number=2),true);
select lives_ok(format('select public.record_loan_cash_event(%L,%L,%L,%L,%L,%L,null,100,0,null,%L,%L::timestamptz)','e0000000-0000-4000-8000-000000000009',current_setting('cash.contract'),current_setting('cash.second_schedule'),'borrower_collection','e8000000-0000-4000-8000-000000000001','e9000000-0000-4000-8000-000000000001','reversible borrower receipt','2026-08-01 17:00:00+00'),'a separate installment receipt can be reversed');
select lives_ok(format('select public.reverse_loan_cash_event(%L,%L,%L)','e0000000-0000-4000-8000-000000000010','e0000000-0000-4000-8000-000000000009','duplicate bank receipt'),'reversal creates a compensating cash operation');
select is((select pending_amount from public.finance_obligation_balances where id=(select obligation_id from public.loan_schedule_obligations where schedule_id=current_setting('cash.second_schedule')::uuid)),'2500.00','reversal restores installment receivable balance');
select is((select count(*)::integer from public.loan_cash_event_reversals where event_id='e0000000-0000-4000-8000-000000000009'),1,'reversal is linked once to its original event');
select * from finish();
rollback;
