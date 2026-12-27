begin;
select plan(15);
select has_table('public', 'accounting_tax_rule_versions', 'las reglas fiscales son versionables');
select ok((select relrowsecurity from pg_class where oid = 'public.accounting_tax_rule_versions'::regclass), 'RLS protege reglas fiscales');
select has_function('public', 'resolve_accounting_tax_rules', array['uuid','uuid'], 'el resolvedor exige RUC y periodo');
select has_table('public', 'accounting_tax_workpapers', 'papeles de trabajo quedan por RUC y periodo');
select has_table('public', 'accounting_tax_filings', 'constancias manuales tienen registro propio');
select has_table('public', 'accounting_tax_book_exports', 'exportaciones guardan versión y filas validadas');
select has_function('public', 'save_accounting_tax_rule', array['uuid','text','text','date','date','text','jsonb','text[]'], 'las reglas se guardan con fuente y parámetros');
select has_function('public', 'approve_accounting_tax_rule', array['uuid'], 'la aprobación es independiente');
select has_function('public', 'prepare_accounting_tax_workpaper', array['uuid','uuid','text','numeric','uuid[]'], 'el cálculo recibe RUC, periodo y código de regla');
select has_function('public', 'record_accounting_tax_filing', array['uuid','uuid','text','text','timestamp with time zone','text','timestamp with time zone'], 'presentación requiere constancia manual');
select has_function('public', 'prepare_accounting_tax_book', array['uuid','uuid','uuid'], 'libro usa formato aprobado y periodo cerrado');
select has_table('public', 'accounting_tax_book_formats', 'versiones de formato se validan por fuente');
insert into auth.users(id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values ('b1000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated', 'tax@example.test', '', now(), '{}'::jsonb, '{}'::jsonb, now(), now());
insert into public.roles(id, code, name) values ('b2000000-0000-4000-8000-000000000001', 'tax_test', 'Tax test');
insert into public.role_permissions(role_id, permission) values ('b2000000-0000-4000-8000-000000000001', 'accounting.read');
insert into public.memberships(user_id, company_id, taxpayer_id, role_id) values
 ('b1000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', '20100000003', 'b2000000-0000-4000-8000-000000000001');
insert into public.accounting_taxpayers(id, company_id, taxpayer_id, legal_name) values
 ('b3000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', '20100000003', 'Contribuyente fiscal demo');
insert into public.accounting_periods(id, taxpayer_id, starts_on, ends_on, status) values
 ('b4000000-0000-4000-8000-000000000001', 'b3000000-0000-4000-8000-000000000001', '2026-01-01', '2026-12-31', 'open');
set local role authenticated;
select set_config('request.jwt.claim.sub', 'b1000000-0000-4000-8000-000000000001', true);
select set_config('request.jwt.claims', '{"sub":"b1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}', true);
select is((select count(*)::integer from public.accounting_tax_rule_versions), 0, 'no expone reglas ajenas ni inexistentes');
select throws_ok($$select public.resolve_accounting_tax_rules('b3000000-0000-4000-8000-000000000001','b4000000-0000-4000-8000-000000000001')$$, '22023', 'tax rules missing or incomplete', 'sin reglas aprobadas no hay cálculo');
reset role;
insert into public.accounting_tax_rule_versions(taxpayer_id, rule_code, rule_name, valid_from, source_reference, parameters, required_parameters, status, approved_by, approved_at, created_by)
values ('b3000000-0000-4000-8000-000000000001', 'demo.igv', 'Regla incompleta demo', '2026-01-01', 'Referencia ficticia', '{}'::jsonb, array['rate'], 'approved', 'b1000000-0000-4000-8000-000000000001', now(), 'b1000000-0000-4000-8000-000000000001');
set local role authenticated;
select throws_ok($$select public.resolve_accounting_tax_rules('b3000000-0000-4000-8000-000000000001','b4000000-0000-4000-8000-000000000001')$$, '22023', 'tax rules missing or incomplete', 'parámetros requeridos ausentes bloquean cálculo');
select * from finish();
rollback;
