begin;
select plan(46);
select has_table('public', 'finance_accounts', 'caja y bancos disponibles');
select has_table('public', 'finance_categories', 'categorías financieras disponibles');
select has_table('public', 'finance_operations', 'operaciones financieras disponibles');
select has_table('public', 'financial_movements', 'movimientos con patas contables disponibles');
select has_table('public', 'finance_obligations', 'cuentas por cobrar y pagar disponibles');
select has_table('public', 'obligation_allocations', 'asignaciones parciales disponibles');
select has_table('public', 'budgets', 'presupuestos versionados disponibles');
select has_table('public', 'budget_lines', 'líneas de presupuesto disponibles');
select ok((select relrowsecurity from pg_class where oid = 'public.finance_operations'::regclass), 'RLS activo en operaciones financieras');
select ok(not has_table_privilege('anon', 'public.finance_accounts', 'select'), 'anon no consulta cuentas');
insert into auth.users(id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values ('90000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated', 'finance-test@example.test', '', now(), '{}'::jsonb, '{}'::jsonb, now(), now());
insert into public.roles(id, code, name) values ('91000000-0000-4000-8000-000000000001', 'finance_test', 'Finance test');
insert into public.role_permissions(role_id, permission) values ('91000000-0000-4000-8000-000000000001', 'finance.write'), ('91000000-0000-4000-8000-000000000001', 'finance.read');
insert into public.memberships(user_id, company_id, role_id) values ('90000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', '91000000-0000-4000-8000-000000000001');
insert into public.finance_accounts(id, company_id, name, account_type, opening_balance, current_balance) values
  ('92000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'Caja de prueba', 'cash', 1000, 1000),
  ('92000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000001', 'Banco de prueba', 'bank', 100, 100);
insert into public.finance_categories(id, company_id, name, flow_type) values
  ('93000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'Operación', 'expense'),
  ('93000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000001', 'Cobros', 'income');
insert into public.budgets(id, company_id, name, version, starts_on, ends_on, status, created_by)
values ('94000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'Presupuesto prueba', 1, '2026-01-01', '2026-12-31', 'active', '90000000-0000-4000-8000-000000000001');
insert into public.budget_lines(budget_id, company_id, category_id, planned_amount)
values ('94000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', '93000000-0000-4000-8000-000000000001', 300);
insert into public.finance_obligations(id, company_id, obligation_type, description, counterparty, total_amount, created_by)
values ('95000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'receivable', 'Factura ficticia', 'Cliente ficticio', 150, '90000000-0000-4000-8000-000000000001');
update public.finance_accounts set opening_status='legacy' where id in ('92000000-0000-4000-8000-000000000001','92000000-0000-4000-8000-000000000002');
set local role authenticated;
select set_config('request.jwt.claim.sub', '90000000-0000-4000-8000-000000000001', true);
select lives_ok($$select public.record_finance_operation('96000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', '92000000-0000-4000-8000-000000000001', 'expense', 125.50, '93000000-0000-4000-8000-000000000001')$$, 'gasto se confirma atómicamente');
select is((select public.record_finance_operation('96000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', '92000000-0000-4000-8000-000000000001', 'expense', 125.50, '93000000-0000-4000-8000-000000000001')), (select id from public.finance_operations where idempotency_key = '96000000-0000-4000-8000-000000000001'), 'reintento idempotente conserva operación');
select is((select current_balance from public.finance_accounts where id = '92000000-0000-4000-8000-000000000001'), 874.50::numeric, 'saldo refleja el gasto una sola vez');
select lives_ok($$select public.record_finance_operation('96000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000001', '92000000-0000-4000-8000-000000000001', 'transfer', 75.25, null, '92000000-0000-4000-8000-000000000002')$$, 'transferencia registra una operación atómica');
select is((select count(*)::integer from public.financial_movements where operation_id = (select id from public.finance_operations where idempotency_key = '96000000-0000-4000-8000-000000000002')), 2, 'transferencia crea ambos extremos');
select is((select current_balance from public.finance_accounts where id = '92000000-0000-4000-8000-000000000001'), 799.25::numeric, 'cuenta origen descuenta transferencia');
select is((select current_balance from public.finance_accounts where id = '92000000-0000-4000-8000-000000000002'), 175.25::numeric, 'cuenta destino recibe transferencia');
select is((select sum(-m.amount_signed) from public.financial_movements m join public.finance_operations o on o.id = m.operation_id where m.category_id = '93000000-0000-4000-8000-000000000001' and o.occurred_at::date between '2026-01-01' and '2026-12-31'), 125.50::numeric, 'ejecución presupuestaria excluye transferencias');
select lives_ok($$select public.record_finance_operation('96000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000001', '92000000-0000-4000-8000-000000000002', 'income', 60, '93000000-0000-4000-8000-000000000002')$$, 'cobro se registra');
select lives_ok($$select public.allocate_obligation('95000000-0000-4000-8000-000000000001', (select id from public.finance_operations where idempotency_key = '96000000-0000-4000-8000-000000000003'), 50)$$, 'obligación admite asignación parcial');
select is((select sum(amount) from public.obligation_allocations where obligation_id = '95000000-0000-4000-8000-000000000001'), 50::numeric, 'saldo pendiente conserva parte no aplicada');
select throws_ok($$select public.allocate_obligation('95000000-0000-4000-8000-000000000001', (select id from public.finance_operations where idempotency_key = '96000000-0000-4000-8000-000000000003'), 20)$$, '22003');
select is((select executed_amount from public.budget_execution where budget_name = 'Presupuesto prueba'), '125.50', 'la vista usada por Finanzas presenta ejecución exacta');
select is((select pending_amount from public.finance_obligation_balances where id='95000000-0000-4000-8000-000000000001'), '100.00', 'la consulta muestra saldo pendiente exacto');
select lives_ok($$select public.create_finance_obligation('a0000000-0000-4000-8000-000000000001','payable','Factura demo','Proveedor demo',75,null,'95000000-0000-4000-8000-000000000002')$$, 'alta de obligación autorizada');
select lives_ok($$select public.create_finance_obligation('a0000000-0000-4000-8000-000000000001','payable','Factura demo','Proveedor demo',75,null,'95000000-0000-4000-8000-000000000002')$$, 'reintento idempotente de alta');
select lives_ok($$select public.request_finance_account('92000000-0000-4000-8000-000000000003','a0000000-0000-4000-8000-000000000001','Banco terceros demo','bank','third_party')$$,'alta de cuenta segregada');
select throws_ok($$select public.record_finance_operation('96000000-0000-4000-8000-000000000008','a0000000-0000-4000-8000-000000000001','92000000-0000-4000-8000-000000000003','income',10,'93000000-0000-4000-8000-000000000002')$$,'22023');
select lives_ok($$select public.apply_finance_control('97000000-0000-4000-8000-000000000001','opening','92000000-0000-4000-8000-000000000003',null,20,'Saldo documentado')$$,'aprobación de saldo inicial');
select throws_ok($$select public.record_finance_operation('96000000-0000-4000-8000-000000000009','a0000000-0000-4000-8000-000000000001','92000000-0000-4000-8000-000000000001','transfer',10,null,'92000000-0000-4000-8000-000000000003')$$,'22023');
select lives_ok($$select public.apply_finance_control('97000000-0000-4000-8000-000000000002','reconciliation','92000000-0000-4000-8000-000000000003',null,19,'Extracto demo')$$,'conciliación guarda extracto');
select lives_ok($$select public.apply_finance_control('97000000-0000-4000-8000-000000000003','reversal','92000000-0000-4000-8000-000000000001',(select id from public.finance_operations where idempotency_key='96000000-0000-4000-8000-000000000001'),null,'Corrección demo')$$,'reverso trazable');
select is((select current_balance from public.finance_accounts where id='92000000-0000-4000-8000-000000000001'),924.75::numeric,'reverso restituye saldo exacto');
select is((select amount-ledger_balance from public.finance_controls where id='97000000-0000-4000-8000-000000000002'),-1::numeric,'conciliación conserva diferencia exacta');
select throws_ok($$select public.apply_finance_control('97000000-0000-4000-8000-000000000004','reversal','92000000-0000-4000-8000-000000000001',(select id from public.finance_operations where idempotency_key='96000000-0000-4000-8000-000000000001'),null,'Duplicado demo')$$,'23505');
select throws_ok($$select public.apply_finance_control('97000000-0000-4000-8000-000000000005','reversal','92000000-0000-4000-8000-000000000002',(select id from public.finance_operations where idempotency_key='96000000-0000-4000-8000-000000000003'),null,'Cobro ya aplicado')$$,'22023');
select throws_ok($$select public.match_finance_statement('98000000-0000-4000-8000-000000000001',(select m.id from public.financial_movements m join public.finance_operations o on o.id=m.operation_id where o.idempotency_key='96000000-0000-4000-8000-000000000003'),'Extracto 001','2026-12-01',59)$$,'22023');
select lives_ok($$select public.match_finance_statement('98000000-0000-4000-8000-000000000001',(select m.id from public.financial_movements m join public.finance_operations o on o.id=m.operation_id where o.idempotency_key='96000000-0000-4000-8000-000000000003'),'Extracto 001','2026-12-01',60)$$,'partida bancaria coincide');
select is((select count(*) from public.finance_statement_matches where statement_ref='Extracto 001'),1::bigint,'partida queda registrada una vez');
select lives_ok($$select public.request_finance_account('92000000-0000-4000-8000-000000000004','a0000000-0000-4000-8000-000000000001','Caja anticipos','cash','advance')$$,'cuenta de anticipos creada');
select lives_ok($$select public.apply_finance_control('97000000-0000-4000-8000-000000000006','opening','92000000-0000-4000-8000-000000000004',null,500,'Apertura ficticia')$$,'saldo inicial de anticipos aprobado');
select lives_ok($$select public.register_finance_advance('99000000-0000-4000-8000-000000000001','96000000-0000-4000-8000-000000000010','a0000000-0000-4000-8000-000000000001','92000000-0000-4000-8000-000000000004','93000000-0000-4000-8000-000000000001',200,'Contraparte demo','Anticipo demo',null)$$,'anticipo crea desembolso y cuenta por cobrar');
select is((select pending_amount from public.finance_advance_balances where id='99000000-0000-4000-8000-000000000001'),'200.00','deuda pendiente inicia por el desembolso');
select lives_ok($$select public.record_finance_operation('96000000-0000-4000-8000-000000000011','a0000000-0000-4000-8000-000000000001','92000000-0000-4000-8000-000000000004','income',80,'93000000-0000-4000-8000-000000000002')$$,'recuperación ingresa efectivo una sola vez');
select lives_ok($$select public.allocate_obligation((select recovery_obligation_id from public.finance_advances where id='99000000-0000-4000-8000-000000000001'),(select id from public.finance_operations where idempotency_key='96000000-0000-4000-8000-000000000011'),80)$$,'recuperación reduce saldo pendiente');
select is((select pending_amount from public.finance_advance_balances where id='99000000-0000-4000-8000-000000000001'),'120.00','recuperación parcial mantiene saldo adeudado');
reset role;
select finish();
rollback;
