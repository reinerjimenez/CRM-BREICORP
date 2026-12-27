begin;
select plan(20);
insert into auth.users(id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at) values
 ('f1000000-0000-4000-8000-000000000001','authenticated','authenticated','contract-author@example.test','',now(),'{}','{}',now(),now()),
 ('f1000000-0000-4000-8000-000000000002','authenticated','authenticated','contract-reviewer@example.test','',now(),'{}','{}',now(),now());
insert into public.roles(id,code,name) values ('f2000000-0000-4000-8000-000000000001','contract_author','Contract author'),('f2000000-0000-4000-8000-000000000002','contract_reviewer','Contract reviewer');
insert into public.role_permissions(role_id,permission) values
 ('f2000000-0000-4000-8000-000000000001','capital.manage'),('f2000000-0000-4000-8000-000000000001','capital.read'),
 ('f2000000-0000-4000-8000-000000000002','capital.manage'),('f2000000-0000-4000-8000-000000000002','capital.read');
insert into public.memberships(user_id,role_id) values ('f1000000-0000-4000-8000-000000000001','f2000000-0000-4000-8000-000000000001'),('f1000000-0000-4000-8000-000000000002','f2000000-0000-4000-8000-000000000002');
insert into public.people(id,company_id,full_name,created_by) values
 ('f3000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','Borrower Demo','f1000000-0000-4000-8000-000000000001'),
 ('f3000000-0000-4000-8000-000000000002','a0000000-0000-4000-8000-000000000001','Investor A','f1000000-0000-4000-8000-000000000001'),
 ('f3000000-0000-4000-8000-000000000003','a0000000-0000-4000-8000-000000000001','Investor B','f1000000-0000-4000-8000-000000000001');
insert into public.capital_tariff_versions(id,currency,minimum_principal,maximum_principal,valid_from,valid_until,borrower_monthly_rate,investor_monthly_rate,placement_fee_rate,advisor_commission_rate,notary_fee,status,created_by,approved_by,approved_at)
 values('f4000000-0000-4000-8000-000000000001','PEN',10000,100000,'2026-01-01','2026-12-31',5,4,4,2,750,'approved','f1000000-0000-4000-8000-000000000001','f1000000-0000-4000-8000-000000000002',now());
insert into public.capital_simulations(id,tariff_version_id,principal,currency,advisor_present,results,created_by)
 values('f5000000-0000-4000-8000-000000000001','f4000000-0000-4000-8000-000000000001',50000,'PEN',true,'{"principal":50000,"currency":"PEN","monthly_interest":2500,"investor_interest":2000,"company_interest":500,"placement_fee":2000,"advisor_commission":1000,"company_commission":0,"notary_fee":750,"tariff_valid_from":"2026-01-01","tariff_valid_until":"2026-12-31"}','f1000000-0000-4000-8000-000000000001');
insert into public.loan_applications(id,company_id,applicant_person_id,assigned_to,requested_principal,currency,status,created_by,approved_by,approved_at)
 values('f6000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','f3000000-0000-4000-8000-000000000001','f1000000-0000-4000-8000-000000000001',50000,'PEN','formalized','f1000000-0000-4000-8000-000000000001','f1000000-0000-4000-8000-000000000002',now());
insert into public.loan_application_investors(application_id,person_id,created_by) values
 ('f6000000-0000-4000-8000-000000000001','f3000000-0000-4000-8000-000000000002','f1000000-0000-4000-8000-000000000001'),
 ('f6000000-0000-4000-8000-000000000001','f3000000-0000-4000-8000-000000000003','f1000000-0000-4000-8000-000000000001');
insert into public.loan_application_proposals(id,application_id,simulation_id,version,terms_snapshot,status,created_by,approved_by,approved_at)
 values('f7000000-0000-4000-8000-000000000001','f6000000-0000-4000-8000-000000000001','f5000000-0000-4000-8000-000000000001',1,'{"tariff_version_id":"f4000000-0000-4000-8000-000000000001","principal":50000,"currency":"PEN","results":{"monthly_interest":2500,"investor_interest":2000,"company_interest":500}}','approved','f1000000-0000-4000-8000-000000000001','f1000000-0000-4000-8000-000000000002',now());
set local role authenticated;
select set_config('request.jwt.claim.sub','f1000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"f1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select set_config('loan.contract_id',public.create_loan_contract('f6000000-0000-4000-8000-000000000001','f7000000-0000-4000-8000-000000000001',12)::text,true);
select ok(current_setting('loan.contract_id')<>'','contract copies approved proposal');
select is((select borrower_monthly_interest from public.loan_contracts where id=current_setting('loan.contract_id')::uuid),2500.00::numeric,'contract freezes borrower monthly interest');
select throws_ok(format('select public.activate_loan_contract(%L::uuid,%L::date)',current_setting('loan.contract_id'),'2026-07-01'),'23514','verified full-principal disbursement evidence required','activation requires disbursement proof');
select lives_ok(format('select public.add_loan_contract_investor(%L::uuid,%L::uuid,30000,4)',current_setting('loan.contract_id'),'f3000000-0000-4000-8000-000000000002'),'first investor allocation is registered');
select is((select monthly_interest from public.loan_contract_investors where contract_id=current_setting('loan.contract_id')::uuid and person_id='f3000000-0000-4000-8000-000000000002'),1200.00::numeric,'S/ 30 000 at 4 percent yields S/ 1 200 monthly rights');
select set_config('loan.evidence_id',public.record_loan_disbursement_evidence(current_setting('loan.contract_id')::uuid,50000,'2026-06-01','Demo disbursement receipt',null)::text,true);
select throws_ok(format('select public.review_loan_disbursement(%L::uuid,%L,%L)',current_setting('loan.evidence_id'),'verified',null),'42501','independent authorized review required','disbursement author cannot self-verify');
select set_config('request.jwt.claim.sub','f1000000-0000-4000-8000-000000000002',true);
select set_config('request.jwt.claims','{"sub":"f1000000-0000-4000-8000-000000000002","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.review_loan_disbursement(%L::uuid,%L,%L)',current_setting('loan.evidence_id'),'verified',null),'second authorized reviewer verifies disbursement');
select throws_ok(format('select public.activate_loan_contract(%L::uuid,%L::date)',current_setting('loan.contract_id'),'2026-07-01'),'23514','investor contributions must equal principal','underfunded principal blocks activation');
select set_config('request.jwt.claim.sub','f1000000-0000-4000-8000-000000000001',true);
select set_config('request.jwt.claims','{"sub":"f1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select lives_ok(format('select public.add_loan_contract_investor(%L::uuid,%L::uuid,20000,4)',current_setting('loan.contract_id'),'f3000000-0000-4000-8000-000000000003'),'second investor allocation is registered');
select is((select sum(contribution_amount) from public.loan_contract_investors where contract_id=current_setting('loan.contract_id')::uuid),50000.00::numeric,'funding allocations cover full principal');
select is((select monthly_interest from public.loan_contract_investors where contract_id=current_setting('loan.contract_id')::uuid and person_id='f3000000-0000-4000-8000-000000000003'),800.00::numeric,'S/ 20 000 at 4 percent yields S/ 800 monthly rights');
select lives_ok(format('select public.activate_loan_contract(%L::uuid,%L::date)',current_setting('loan.contract_id'),'2026-07-01'),'funded contract activates and creates schedule');
select is((select count(*)::integer from public.loan_schedule where contract_id=current_setting('loan.contract_id')::uuid),12,'twelve monthly periods are generated');
select is((select borrower_interest from public.loan_schedule where contract_id=current_setting('loan.contract_id')::uuid and period_number=1),2500.00::numeric,'monthly borrower interest is S/ 2 500');
select is((select principal_due from public.loan_schedule where contract_id=current_setting('loan.contract_id')::uuid and period_number=12),50000.00::numeric,'final installment returns S/ 50 000 principal');
select is((select sum(interest_due) from public.loan_schedule_investor_rights r join public.loan_schedule s on s.id=r.schedule_id where s.contract_id=current_setting('loan.contract_id')::uuid and s.period_number=1),2000.00::numeric,'monthly investor rights total S/ 2 000');
select is((select sum(r.principal_due) from public.loan_schedule_investor_rights r join public.loan_schedule s on s.id=r.schedule_id where s.contract_id=current_setting('loan.contract_id')::uuid and s.period_number=12),50000.00::numeric,'final principal is fully allocated to investors');
select is((select company_monthly_interest from public.loan_contracts where id=current_setting('loan.contract_id')::uuid),500.00::numeric,'company retains S/ 500 monthly interest margin');
reset role;
insert into public.capital_tariff_versions(currency,minimum_principal,maximum_principal,valid_from,valid_until,borrower_monthly_rate,investor_monthly_rate,placement_fee_rate,advisor_commission_rate,notary_fee,status,created_by,approved_by,approved_at)
 values('PEN',10000,100000,'2027-01-01',null,8,7,5,2,900,'approved','f1000000-0000-4000-8000-000000000001','f1000000-0000-4000-8000-000000000002',now());
select is((select borrower_monthly_interest from public.loan_contracts where id=current_setting('loan.contract_id')::uuid),2500.00::numeric,'future tariff does not change activated contract');
select is((select (terms_snapshot->>'tariff_version_id')::uuid from public.loan_contracts where id=current_setting('loan.contract_id')::uuid),'f4000000-0000-4000-8000-000000000001'::uuid,'contract retains original tariff version snapshot');
select * from finish();
rollback;
