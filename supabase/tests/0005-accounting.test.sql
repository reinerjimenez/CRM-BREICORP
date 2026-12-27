begin;
select plan(100);
select has_table('public', 'accounting_taxpayers', 'se registran RUC contables');
select has_table('public', 'accounting_chart_versions', 'PCGE se versiona');
select has_table('public', 'accounting_periods', 'periodos contables disponibles');
select has_table('public', 'accounting_journal_entries', 'asientos disponibles');
select has_table('public', 'accounting_journal_lines', 'partida doble disponible');
select has_table('public', 'accounting_fixed_assets', 'activos fijos disponibles');
select has_table('public', 'accounting_dimensions', 'dimensiones contables disponibles');
select has_table('public', 'accounting_source_documents', 'compras y ventas registrables');
select has_table('public', 'accounting_provisions', 'provisiones contables disponibles');
select has_view('public', 'accounting_journal', 'consulta del diario disponible');
select has_view('public', 'accounting_general_ledger', 'consulta del mayor disponible');
select has_view('public', 'accounting_trial_balance', 'balance de comprobación disponible');
select ok((select relrowsecurity from pg_class where oid = 'public.accounting_journal_entries'::regclass), 'RLS activo en asientos');
select ok(not has_table_privilege('anon', 'public.accounting_taxpayers', 'select'), 'anon no consulta RUC contables');
insert into auth.users(id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values ('a1000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated', 'accounting@example.test', '', now(), '{}'::jsonb, '{}'::jsonb, now(), now());
insert into public.roles(id, code, name) values ('a2000000-0000-4000-8000-000000000001', 'accounting_test', 'Accounting test');
insert into public.role_permissions(role_id, permission) values
 ('a2000000-0000-4000-8000-000000000001', 'accounting.read'),
 ('a2000000-0000-4000-8000-000000000001', 'accounting.write');
insert into public.memberships(user_id, company_id, taxpayer_id, role_id) values
 ('a1000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', '20100000001', 'a2000000-0000-4000-8000-000000000001');
insert into public.accounting_taxpayers(id, company_id, taxpayer_id, legal_name) values
 ('a3000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', '20100000001', 'Breicorp Demo'),
 ('a3000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000001', '20100000002', 'RUC restringido demo');
insert into public.accounting_chart_versions(id, taxpayer_id, version, source_reference, valid_from, status) values
 ('a4000000-0000-4000-8000-000000000001', 'a3000000-0000-4000-8000-000000000001', 'PCGE-demo-2026', 'PCGE ficticio de prueba', '2026-01-01', 'active');
insert into public.accounting_accounts(id, chart_version_id, code, name, account_type) values
 ('a5000000-0000-4000-8000-000000000001', 'a4000000-0000-4000-8000-000000000001', '101', 'Bancos demo', 'asset'),
 ('a5000000-0000-4000-8000-000000000002', 'a4000000-0000-4000-8000-000000000001', '631', 'Gastos demo', 'expense'),
 ('a5000000-0000-4000-8000-000000000003', 'a4000000-0000-4000-8000-000000000001', '391', 'Depreciación acumulada demo', 'asset');
insert into public.accounting_periods(id, taxpayer_id, starts_on, ends_on, status, closed_at, closed_by) values
 ('a6000000-0000-4000-8000-000000000001', 'a3000000-0000-4000-8000-000000000001', '2026-01-01', '2026-12-31', 'open', null, null),
 ('a6000000-0000-4000-8000-000000000002', 'a3000000-0000-4000-8000-000000000001', '2025-01-01', '2025-12-31', 'closed', now(), 'a1000000-0000-4000-8000-000000000001');
insert into public.finance_accounts(id, company_id, name, account_type, opening_balance, current_balance, opening_status)
values ('a7000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'Banco contable demo', 'bank', 1000, 1000, 'legacy');
insert into public.finance_categories(id, company_id, name, flow_type) values
 ('a8000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'Gasto contable demo', 'expense');
insert into public.finance_operations(id, company_id, idempotency_key, operation_type, account_id, category_id, amount, occurred_at, actor_id) values
 ('a9000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'aa000000-0000-4000-8000-000000000001', 'expense', 'a7000000-0000-4000-8000-000000000001', 'a8000000-0000-4000-8000-000000000001', 1200, '2026-06-30 12:00:00+00', 'a1000000-0000-4000-8000-000000000001');
insert into public.accounting_event_mappings(taxpayer_id, event_type, category_id, counterpart_account_id, category_account_id) values
 ('a3000000-0000-4000-8000-000000000001', 'finance.expense', 'a8000000-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000002');
insert into public.accounting_fixed_assets(id, taxpayer_id, name, acquired_on, placed_in_service_on, cost, useful_life_months, asset_account_id, expense_account_id, accumulated_account_id) values
 ('ab000000-0000-4000-8000-000000000001', 'a3000000-0000-4000-8000-000000000001', 'Equipo ficticio', '2026-01-01', '2026-01-01', 1200, 12, 'a5000000-0000-4000-8000-000000000001', 'a5000000-0000-4000-8000-000000000002', 'a5000000-0000-4000-8000-000000000003');
set local role authenticated;
select set_config('request.jwt.claim.sub', 'a1000000-0000-4000-8000-000000000001', true);
select set_config('request.jwt.claims', '{"sub":"a1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}', true);
select is((select count(*)::integer from public.accounting_taxpayers), 1, 'RLS limita lectura al RUC autorizado');
select lives_ok($$select public.post_finance_operation('a3000000-0000-4000-8000-000000000001','a9000000-0000-4000-8000-000000000001','a6000000-0000-4000-8000-000000000001','ac000000-0000-4000-8000-000000000001')$$, 'operación aprobada genera asiento');
select is((select count(*)::integer from public.accounting_journal_entries where source_type='finance_operation' and source_id='a9000000-0000-4000-8000-000000000001'), 1, 'origen de tesorería queda único');
select is((select sum(debit) from public.accounting_journal_lines where journal_entry_id=(select id from public.accounting_journal_entries where source_type='finance_operation' and source_id='a9000000-0000-4000-8000-000000000001')), 1200::numeric, 'débito corresponde al importe');
select is((select sum(credit) from public.accounting_journal_lines where journal_entry_id=(select id from public.accounting_journal_entries where source_type='finance_operation' and source_id='a9000000-0000-4000-8000-000000000001')), 1200::numeric, 'crédito equilibra el importe');
select is((select public.post_finance_operation('a3000000-0000-4000-8000-000000000001','a9000000-0000-4000-8000-000000000001','a6000000-0000-4000-8000-000000000001','ac000000-0000-4000-8000-000000000002')), (select id from public.accounting_journal_entries where source_type='finance_operation' and source_id='a9000000-0000-4000-8000-000000000001'), 'reintento no duplica el asiento');
select throws_ok($$select public.post_finance_operation('a3000000-0000-4000-8000-000000000002','a9000000-0000-4000-8000-000000000001','a6000000-0000-4000-8000-000000000001','ac000000-0000-4000-8000-000000000003')$$, '42501');
select throws_ok($$select public.post_finance_operation('a3000000-0000-4000-8000-000000000001','a9000000-0000-4000-8000-000000000001','a6000000-0000-4000-8000-000000000002','ac000000-0000-4000-8000-000000000004')$$, '22023');
select lives_ok($$select public.prepare_fixed_asset_depreciation('a3000000-0000-4000-8000-000000000001','ab000000-0000-4000-8000-000000000001','a6000000-0000-4000-8000-000000000001','ac000000-0000-4000-8000-000000000005')$$, 'depreciación prepara asiento revisable');
select is((select status from public.accounting_journal_entries where source_type='fixed_asset_depreciation'), 'draft', 'depreciación queda pendiente de revisión');
select is((select sum(debit) from public.accounting_journal_lines where journal_entry_id=(select id from public.accounting_journal_entries where source_type='fixed_asset_depreciation')), 100::numeric, 'depreciación mensual lineal es exacta');
select is((select sum(credit) from public.accounting_journal_lines where journal_entry_id=(select id from public.accounting_journal_entries where source_type='fixed_asset_depreciation')), 100::numeric, 'asiento de depreciación está equilibrado');
select is((select status from public.accounting_periods where id='a6000000-0000-4000-8000-000000000002'), 'closed', 'el cálculo no cambia periodos cerrados');
select lives_ok($$select public.prepare_accounting_journal('a3000000-0000-4000-8000-000000000001','a6000000-0000-4000-8000-000000000001','2026-07-01','Ajuste ficticio','adjustment','ajuste-demo','ac000000-0000-4000-8000-000000000006','[{"account_id":"a5000000-0000-4000-8000-000000000002","debit":"25.00","credit":"0"},{"account_id":"a5000000-0000-4000-8000-000000000001","debit":"0","credit":"25.00"}]'::jsonb)$$, 'ajuste balanceado queda preparado');
select is((select status from public.accounting_journal_entries where source_id='ajuste-demo'), 'draft', 'ajuste requiere revisión antes de contabilizar');
select lives_ok($$select public.post_accounting_draft((select id from public.accounting_journal_entries where source_id='ajuste-demo'))$$, 'contador confirma borrador en periodo abierto');
select is((select status from public.accounting_journal_entries where source_id='ajuste-demo'), 'posted', 'ajuste confirmado queda contabilizado');
select lives_ok($$select public.reverse_accounting_entry((select id from public.accounting_journal_entries where source_id='ajuste-demo'),'a6000000-0000-4000-8000-000000000001','2026-07-02','ac000000-0000-4000-8000-000000000007','Corrección ficticia')$$, 'reverso crea asiento inverso trazable');
select is((select sum(debit) from public.accounting_journal_lines where journal_entry_id=(select id from public.accounting_journal_entries where source_type='reversal')), 25::numeric, 'reverso invierte debe');
select is((select sum(credit) from public.accounting_journal_lines where journal_entry_id=(select id from public.accounting_journal_entries where source_type='reversal')), 25::numeric, 'reverso invierte haber');
select lives_ok($$select public.register_accounting_document('ad000000-0000-4000-8000-000000000001','a3000000-0000-4000-8000-000000000001','purchase','F001','F001','00000001','2026-07-03','Proveedor ficticio','20999999991','PEN',1,50,0,50,'cash')$$, 'documento de compra se registra para revisión');
select is((select status from public.accounting_source_documents where id='ad000000-0000-4000-8000-000000000001'), 'received', 'documento no contabiliza por su sola carga');
select lives_ok($$select public.post_accounting_draft((select id from public.accounting_journal_entries where source_type='fixed_asset_depreciation'))$$, 'depreciación revisada se confirma en periodo abierto');
select is((select accumulated_depreciation from public.accounting_fixed_assets where id='ab000000-0000-4000-8000-000000000001'), 100::numeric, 'confirmación actualiza acumulado exacto');
select lives_ok($$select public.close_accounting_period('a3000000-0000-4000-8000-000000000001','a6000000-0000-4000-8000-000000000001','Cierre ficticio de pruebas')$$, 'periodo sin borradores cierra con auditoría');
select is((select status from public.accounting_periods where id='a6000000-0000-4000-8000-000000000001'), 'closed', 'periodo queda cerrado');
select is((select sum(debit) from public.accounting_trial_balance where period_id='a6000000-0000-4000-8000-000000000001'), 1350::numeric, 'balance cerrado conserva el debe contabilizado');
select is((select sum(credit) from public.accounting_trial_balance where period_id='a6000000-0000-4000-8000-000000000001'), 1350::numeric, 'balance cerrado conserva el haber contabilizado');
select is((select count(*) from public.accounting_general_ledger where period_id='a6000000-0000-4000-8000-000000000001'), 8::bigint, 'el mayor del periodo cerrado conserva las líneas');
select is((select count(*) from public.accounting_financial_statement where taxpayer_id='a3000000-0000-4000-8000-000000000002'), 0::bigint, 'el reporte no devuelve datos de otro RUC');
select throws_ok($$select public.create_accounting_taxpayer('a0000000-0000-4000-8000-000000000001','20100000003','Cliente demo')$$, '42501', 'not authorized', 'el contador de RUC no da de alta contribuyentes');
select throws_ok($$select public.configure_accounting('a3000000-0000-4000-8000-000000000002','period','{"starts_on":"2027-01-01","ends_on":"2027-01-31"}')$$, '42501', 'not authorized', 'no configura otro RUC');
select set_config('request.jwt.claims', '{"sub":"a1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal1"}', true);
select throws_ok($$select public.configure_accounting('a3000000-0000-4000-8000-000000000001','period','{"starts_on":"2027-01-01","ends_on":"2027-01-31"}')$$, '42501', 'not authorized', 'configuración requiere AAL2');
select set_config('request.jwt.claims', '{"sub":"a1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}', true);
select throws_ok($$select public.configure_accounting('a3000000-0000-4000-8000-000000000001','period','{"starts_on":"2026-12-31","ends_on":"2027-01-31"}')$$, '23505', 'overlapping period', 'rechaza fechas superpuestas');
select lives_ok($$select public.configure_accounting('a3000000-0000-4000-8000-000000000001','period','{"starts_on":"2027-01-01","ends_on":"2027-01-31"}')$$, 'abre nuevo periodo del RUC asignado');
select lives_ok($$select public.configure_accounting('a3000000-0000-4000-8000-000000000001','chart','{"version":"PCGE-2025","source_reference":"Prueba ficticia","starts_on":"2025-01-01","ends_on":"2025-12-31"}')$$, 'crea versión del plan');
select throws_ok($$select public.configure_accounting('a3000000-0000-4000-8000-000000000001','chart','{"version":"PCGE-2027","source_reference":"Prueba ficticia","starts_on":"2027-01-01","ends_on":"2027-12-31"}')$$, '23505', 'overlapping chart', 'impide vigencias ambiguas de plan');
select lives_ok($$select public.configure_accounting('a3000000-0000-4000-8000-000000000001','account','{"chart_id":"a4000000-0000-4000-8000-000000000001","code":"501","name":"Capital demo","account_type":"equity"}')$$, 'registra cuenta para apertura');
select lives_ok($$select public.configure_accounting('a3000000-0000-4000-8000-000000000001','asset','{"chart_id":"a4000000-0000-4000-8000-000000000001","account_a":"a5000000-0000-4000-8000-000000000001","account_b":"a5000000-0000-4000-8000-000000000002","account_c":"a5000000-0000-4000-8000-000000000003","name":"Segundo activo demo","acquired_on":"2027-01-01","placed_in_service_on":"2027-01-01","cost":"1000","residual_value":"0","life_months":"10"}')$$, 'registra activo con sus tres cuentas');
select lives_ok($$select public.prepare_accounting_journal(
  'a3000000-0000-4000-8000-000000000001', p.id, p.starts_on, 'Apertura ficticia', 'opening_balance', p.id::text,
  'ac000000-0000-4000-8000-000000000011', jsonb_build_array(
    jsonb_build_object('account_id','a5000000-0000-4000-8000-000000000001','debit',500,'credit',0),
    jsonb_build_object('account_id',(select id from public.accounting_accounts where code='501'),'debit',0,'credit',500)))
  from public.accounting_periods p where p.starts_on='2027-01-01'$$, 'prepara apertura balanceada');
select is((select count(*) from public.accounting_journal_entries where source_type='opening_balance' and status='draft'), 1::bigint, 'apertura queda en borrador para revisión');
select throws_ok($$select public.prepare_accounting_journal(
  'a3000000-0000-4000-8000-000000000001', p.id, p.starts_on, 'Apertura duplicada', 'opening_balance', 'duplicado',
  'ac000000-0000-4000-8000-000000000012', jsonb_build_array(
    jsonb_build_object('account_id','a5000000-0000-4000-8000-000000000001','debit',500,'credit',0),
    jsonb_build_object('account_id',(select id from public.accounting_accounts where code='501'),'debit',0,'credit',500)))
  from public.accounting_periods p where p.starts_on='2027-01-01'$$, '22023', 'invalid opening balance', 'bloquea segunda apertura bajo otra referencia');
reset role;
insert into public.finance_categories(id, company_id, name, flow_type)
values ('a8000000-0000-4000-8000-000000000009','a0000000-0000-4000-8000-000000000001','Ingreso contable prueba','income');
insert into public.role_permissions(role_id, permission)
values ('a2000000-0000-4000-8000-000000000001','identity.manage');
insert into public.memberships(user_id, company_id, role_id)
values ('a1000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','a2000000-0000-4000-8000-000000000001');
set local role authenticated;
select lives_ok($$select public.create_accounting_taxpayer('a0000000-0000-4000-8000-000000000001','20100000003','Cliente ficticio')$$, 'propietario puede dar de alta al cliente');
select is((select is_internal from public.accounting_taxpayers where taxpayer_id='20100000003'), false, 'cliente no se registra como RUC propio');
select lives_ok($$select public.configure_accounting('a3000000-0000-4000-8000-000000000001','mapping','{"chart_id":"a4000000-0000-4000-8000-000000000001","account_a":"a5000000-0000-4000-8000-000000000001","account_b":"a5000000-0000-4000-8000-000000000002","category_id":"a8000000-0000-4000-8000-000000000009","event_type":"finance.income"}')$$, 'registra un mapeo con cuentas y categoría del ámbito autorizado');
reset role;
select is((select count(*) from public.audit_events where actor_id='a1000000-0000-4000-8000-000000000001' and action='accounting.taxpayer.created'), 1::bigint, 'alta del RUC queda auditada');
insert into public.financial_movements(id,company_id,operation_id,account_id,category_id,movement_type,amount_signed)
values ('ae000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001',
 'a9000000-0000-4000-8000-000000000001','a7000000-0000-4000-8000-000000000001',
 'a8000000-0000-4000-8000-000000000001','expense',-1200);
insert into public.finance_statement_matches(id,company_id,account_id,movement_id,statement_ref,statement_date,statement_amount,actor_id)
values ('af000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001',
 'a7000000-0000-4000-8000-000000000001','ae000000-0000-4000-8000-000000000001','Extracto ficticio 01','2026-06-30',-1200,
 'a1000000-0000-4000-8000-000000000001');
insert into public.role_permissions(role_id,permission)
values ('a2000000-0000-4000-8000-000000000001','finance.read');
set local role authenticated;

select lives_ok($$select public.register_accounting_document('ad000000-0000-4000-8000-000000000002',
 'a3000000-0000-4000-8000-000000000001','purchase','01','F202','001','2027-01-10','Proveedor ficticio','20999999991','PEN',
 1, 100, 18, 118, 'credit')$$, 'registra un comprobante con tributo declarado');
select throws_ok($$select public.review_accounting_document('ad000000-0000-4000-8000-000000000002','accepted',null)$$,
 '22023','invalid review transition','la aceptación requiere revisión');
select lives_ok($$select public.review_accounting_document('ad000000-0000-4000-8000-000000000002','in_review',null)$$, 'inicia revisión');
select throws_ok($$select public.review_accounting_document('ad000000-0000-4000-8000-000000000002','observed','')$$,
 '22023','invalid review','exige un motivo de observación');
select lives_ok($$select public.review_accounting_document('ad000000-0000-4000-8000-000000000002','observed','Verificar original')$$, 'registra observación');
select lives_ok($$select public.review_accounting_document('ad000000-0000-4000-8000-000000000002','in_review',null)$$, 'permite retomar revisión');
select lives_ok($$select public.review_accounting_document('ad000000-0000-4000-8000-000000000002','accepted',null)$$, 'acepta tras revisión');
select throws_ok($$select public.prepare_accounting_journal('a3000000-0000-4000-8000-000000000001',
 (select id from public.accounting_periods where starts_on='2027-01-01'),'2027-01-10','Compra ficticia','purchase',
 'ad000000-0000-4000-8000-000000000002','ac000000-0000-4000-8000-000000000014','[]')$$,
 '22023','document review required','exige usar el flujo contable del comprobante');
select lives_ok($$select public.prepare_accounting_document_entry('ad000000-0000-4000-8000-000000000002',
 (select id from public.accounting_periods where starts_on='2027-01-01'),
 'a5000000-0000-4000-8000-000000000002','a5000000-0000-4000-8000-000000000001',
 'a5000000-0000-4000-8000-000000000003','ac000000-0000-4000-8000-000000000015')$$, 'genera borrador vinculado al comprobante');
select is((select total_debit from public.accounting_journal where source_id='ad000000-0000-4000-8000-000000000002'),
 118::numeric,'el importe registrado coincide con el asiento');
select is((select count(*) from public.accounting_journal_lines where journal_entry_id=(
 select journal_entry_id from public.accounting_source_documents where id='ad000000-0000-4000-8000-000000000002')),
 3::bigint,'separa base, tributo y contrapartida');
select is((select public.prepare_accounting_document_entry('ad000000-0000-4000-8000-000000000002',
 (select id from public.accounting_periods where starts_on='2027-01-01'),
 'a5000000-0000-4000-8000-000000000002','a5000000-0000-4000-8000-000000000001',
 'a5000000-0000-4000-8000-000000000003','ac000000-0000-4000-8000-000000000016')),
 (select journal_entry_id from public.accounting_source_documents where id='ad000000-0000-4000-8000-000000000002'),
 'reintentar conserva el borrador original');
select is((select count(*) from public.accounting_bank_candidates where movement_id='ae000000-0000-4000-8000-000000000001'),
 1::bigint,'la partida de Tesorería y su asiento aparecen juntos');
select throws_ok($$select public.reconcile_accounting_movement('a3000000-0000-4000-8000-000000000001',
 'ae000000-0000-4000-8000-000000000001',(select id from public.accounting_journal_entries where source_type='finance_operation'),
 'Extracto ficticio 01','2026-06-30',1199)$$,'22023','invalid bank reconciliation','rechaza un importe distinto al extracto');
select lives_ok($$select public.reconcile_accounting_movement('a3000000-0000-4000-8000-000000000001',
 'ae000000-0000-4000-8000-000000000001',(select id from public.accounting_journal_entries where source_type='finance_operation'),
 'Extracto ficticio 01','2026-06-30',1200)$$,'concilia el comprobante bancario con su asiento');
select is((select public.reconcile_accounting_movement('a3000000-0000-4000-8000-000000000001',
 'ae000000-0000-4000-8000-000000000001',(select id from public.accounting_journal_entries where source_type='finance_operation'),
 'Extracto ficticio 01','2026-06-30',1200)),
 (select reconciliation_id from public.accounting_bank_candidates where movement_id='ae000000-0000-4000-8000-000000000001'),
 'el reintento devuelve la misma conciliación');
reset role;
set local role authenticated;
select lives_ok($$select public.configure_accounting('a3000000-0000-4000-8000-000000000001','dimension',
 '{"code":"centro","name":"Centro demo","dimension_type":"cost_center"}')$$,'crea un catálogo de dimensiones');
select lives_ok($$select public.configure_accounting('a3000000-0000-4000-8000-000000000001','dimension_value',
 jsonb_build_object('code','ope','name','Operaciones demo','dimension_id',(select id from public.accounting_dimensions where code='CENTRO')))$$,
 'crea un valor del catálogo');
select throws_ok($$select public.configure_accounting('a3000000-0000-4000-8000-000000000002','dimension_value',
 jsonb_build_object('code','ajeno','name','Operaciones demo','dimension_id',(select id from public.accounting_dimensions where code='CENTRO')))$$,
 '22023','dimension unavailable','una dimensión no se asigna a otro RUC');
select lives_ok($$select public.prepare_accounting_journal('a3000000-0000-4000-8000-000000000001',
 (select id from public.accounting_periods where starts_on='2027-01-01'),'2027-01-11','Ajuste por centro','adjustment',
 'centro-demo','ac000000-0000-4000-8000-000000000021',
 jsonb_build_array(
   jsonb_build_object('account_id','a5000000-0000-4000-8000-000000000002','debit',30,'credit',0,
     'dimension_value_id',(select id from public.accounting_dimension_values where code='OPE')),
   jsonb_build_object('account_id','a5000000-0000-4000-8000-000000000001','debit',0,'credit',30,
     'dimension_value_id',(select id from public.accounting_dimension_values where code='OPE'))))$$,
 'un ajuste admite un centro autorizado');
select lives_ok($$select public.post_accounting_draft((select id from public.accounting_journal_entries where source_id='centro-demo'))$$,
 'contabiliza el ajuste dimensionado');
select is((select sum(debit) from public.accounting_general_ledger where dimension_value_name='Operaciones demo'),30::numeric,
 'el libro mayor permite consultar por dimensión');
select lives_ok($$select public.register_accounting_document('ad000000-0000-4000-8000-000000000003',
 'a3000000-0000-4000-8000-000000000001','purchase','01','f202','001','2027-01-10','Emisor ficticio B','20999999992',
 'USD',3.75434,100,18,443.01,'credit')$$,'otra compra admite misma serie y número con distinto emisor');
select throws_ok($$select public.register_accounting_document('ad000000-0000-4000-8000-000000000004',
 'a3000000-0000-4000-8000-000000000001','purchase','01',' F202 ','001','2027-01-10','Emisor ficticio B','20999999992',
 'USD',3.75434,110,18,480.56,'credit')$$,'23505','document duplicate conflict','normaliza la referencia y rechaza datos contradictorios');
select lives_ok($$select public.review_accounting_document('ad000000-0000-4000-8000-000000000003','in_review',null)$$,
 'revisa el documento en dólares');
select lives_ok($$select public.review_accounting_document('ad000000-0000-4000-8000-000000000003','accepted',null)$$,
 'acepta el documento extranjero');
select lives_ok($$select public.prepare_accounting_document_entry('ad000000-0000-4000-8000-000000000003',
 (select id from public.accounting_periods where starts_on='2027-01-01'),
 'a5000000-0000-4000-8000-000000000002','a5000000-0000-4000-8000-000000000001',
 'a5000000-0000-4000-8000-000000000003','ac000000-0000-4000-8000-000000000022')$$,'prepara el asiento en soles');
select is((select debit from public.accounting_journal_lines where description='Tributo declarado' and journal_entry_id=(
 select journal_entry_id from public.accounting_source_documents where id='ad000000-0000-4000-8000-000000000003')),
 67.58::numeric,'convierte el tributo con precisión decimal');
select is((select total_debit from public.accounting_journal where source_id='ad000000-0000-4000-8000-000000000003'),
 443.01::numeric,'el asiento convertido coincide con el total');
select lives_ok($$select public.reverse_accounting_entry(
 (select id from public.accounting_journal_entries where source_type='fixed_asset_depreciation'),
 (select id from public.accounting_periods where starts_on='2027-01-01'),
 '2027-01-12','ac000000-0000-4000-8000-000000000023','Corrección de activo demo')$$,'revierte la depreciación en un periodo abierto');
select is((select accumulated_depreciation from public.accounting_fixed_assets where id='ab000000-0000-4000-8000-000000000001'),
 0::numeric,'el reverso resta el importe exacto del acumulado');
select is((select public.reverse_accounting_entry(
 (select id from public.accounting_journal_entries where source_type='fixed_asset_depreciation'),
 (select id from public.accounting_periods where starts_on='2027-01-01'),
 '2027-01-12','ac000000-0000-4000-8000-000000000024','Corrección de activo demo')),
 (select id from public.accounting_journal_entries where source_type='reversal' and source_id=
  (select id::text from public.accounting_journal_entries where source_type='fixed_asset_depreciation')),
 'reintentar devuelve el reverso existente');
select is((select sum(debit) from public.accounting_trial_balance where period_id='a6000000-0000-4000-8000-000000000001'),
 1350::numeric,'el reverso no cambia el balance del periodo cerrado');
reset role;
set local role authenticated;
select is((select debit_total::numeric from public.accounting_period_snapshots
  where period_id='a6000000-0000-4000-8000-000000000001'),1350::numeric,'el cierre guarda un balance histórico');
select set_config('request.jwt.claims','{"sub":"a1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal1"}',true);
select throws_ok($$select public.reopen_accounting_period('a3000000-0000-4000-8000-000000000001',
 'a6000000-0000-4000-8000-000000000001','Reapertura ficticia')$$,'42501','not authorized','reapertura requiere segundo factor');
select set_config('request.jwt.claims','{"sub":"a1000000-0000-4000-8000-000000000001","role":"authenticated","aal":"aal2"}',true);
select lives_ok($$select public.reopen_accounting_period('a3000000-0000-4000-8000-000000000001',
 'a6000000-0000-4000-8000-000000000001','Reapertura ficticia')$$,'reabre por aprobación sin eliminar el cierre anterior');
select is((select status from public.accounting_periods where id='a6000000-0000-4000-8000-000000000001'),'open','periodo queda abierto');
select lives_ok($$select public.close_accounting_period('a3000000-0000-4000-8000-000000000001',
 'a6000000-0000-4000-8000-000000000001','Segundo cierre ficticio')$$,'puede cerrar de nuevo después de revisar');
select is((select count(*) from public.accounting_period_snapshots where period_id='a6000000-0000-4000-8000-000000000001'),
 2::bigint,'conserva ambas versiones del cierre');
reset role;
select is((select count(*) from public.audit_events where action='accounting.period.reopened'
 and target_id='a6000000-0000-4000-8000-000000000001'),1::bigint,'reapertura queda auditada');
select * from finish();
rollback;
