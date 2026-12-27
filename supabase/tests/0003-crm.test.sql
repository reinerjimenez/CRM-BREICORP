begin;
select plan(28);
select has_table('public', 'people', 'directorio de personas disponible');
select has_table('public', 'campaigns', 'campañas comerciales disponibles');
select has_table('public', 'prospects', 'prospectos relacionados a empresa y responsable');
select has_table('public', 'opportunities', 'oportunidades comerciales disponibles');
select has_table('public', 'activities', 'historial de actividades disponible');
select has_table('public', 'contracts', 'contratos de oportunidades ganadas disponibles');
select has_table('public', 'crm_tasks', 'tareas de seguimiento disponibles');
select ok((select relrowsecurity from pg_class where oid = 'public.prospects'::regclass), 'RLS activo en prospectos');
select ok((select relrowsecurity from pg_class where oid = 'public.opportunities'::regclass), 'RLS activo en oportunidades');
select ok(not has_table_privilege('anon', 'public.people', 'select'), 'anon no consulta personas');
insert into auth.users(id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values
  ('60000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated', 'crm-owner@example.test', '', now(), '{}'::jsonb, '{}'::jsonb, now(), now()),
  ('60000000-0000-4000-8000-000000000002', 'authenticated', 'authenticated', 'unassigned@example.test', '', now(), '{}'::jsonb, '{}'::jsonb, now(), now());
insert into public.campaigns(id, company_id, name, cost, created_by)
values ('80000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'Campaña ficticia', 125.50, '60000000-0000-4000-8000-000000000001');
insert into public.roles(id, code, name) values ('70000000-0000-4000-8000-000000000001', 'crm_test', 'CRM test');
insert into public.role_permissions(role_id, permission) values
  ('70000000-0000-4000-8000-000000000001', 'crm.create'),
  ('70000000-0000-4000-8000-000000000001', 'crm.read'),
  ('70000000-0000-4000-8000-000000000001', 'identity.manage');
insert into public.memberships(user_id, company_id, role_id)
values ('60000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', '70000000-0000-4000-8000-000000000001');
set local role authenticated;
select set_config('request.jwt.claim.sub', '60000000-0000-4000-8000-000000000001', true);
select lives_ok($$select public.create_prospect('a0000000-0000-4000-8000-000000000001', 'Persona Demo', 'DNI', '12.345.678', 'persona@example.test', null, '80000000-0000-4000-8000-000000000001')$$, 'usuario autorizado crea persona y prospecto');
select lives_ok($$select public.create_campaign('a0000000-0000-4000-8000-000000000001', 'Campaña nueva', 250.00)$$, 'usuario autorizado crea campaña y registra costo');
select is((select count(*)::integer from public.people where document_normalized = '12345678'), 1, 'documento normalizado queda único');
select is((select count(*)::integer from public.opportunities), 1, 'crear prospecto genera oportunidad asignada');
select is((select count(*)::integer from public.activities where kind = 'status_change'), 1, 'crear prospecto registra actividad');
select lives_ok($$select public.create_follow_up((select id from public.prospects where owner_id = (select auth.uid()) limit 1), 'Llamar mañana', now() + interval '1 day')$$, 'usuario autorizado programa seguimiento');
select is((select count(*)::integer from public.crm_tasks where status = 'open'), 1, 'seguimiento queda asignado al responsable');
select throws_ok($$select public.create_prospect('a0000000-0000-4000-8000-000000000001', 'Duplicado Demo', 'DNI', '12345678', null, null, null)$$, '23505');
update public.opportunities set stage = 'won' where assigned_to = (select auth.uid());
select is((select count(*)::integer from public.contracts), 1, 'ganar oportunidad crea un contrato');
select is((select count(*)::integer from public.activities where kind = 'status_change'), 2, 'ganar oportunidad conserva y agrega historial');
select is((select count(*)::integer from public.prospects where status = 'won'), 1, 'prospecto conserva estado ganado');
select is((select count(*)::integer from public.contracts where campaign_id = '80000000-0000-4000-8000-000000000001' and responsible_id = (select auth.uid())), 1, 'contrato conserva campaña y responsable');
select set_config('request.jwt.claim.sub', '60000000-0000-4000-8000-000000000002', true);
select is((select count(*)::integer from public.opportunities), 0, 'usuario no asignado no obtiene oportunidades');
reset role;
reset role;
insert into public.departments(id,company_id,name) values('b1000000-0000-4000-8000-000000000001','a0000000-0000-4000-8000-000000000001','Ventas');
insert into public.memberships(user_id,company_id,department_id,role_id)
values('60000000-0000-4000-8000-000000000002','a0000000-0000-4000-8000-000000000001','b1000000-0000-4000-8000-000000000001','70000000-0000-4000-8000-000000000001');
set local role authenticated;
select set_config('request.jwt.claim.sub','60000000-0000-4000-8000-000000000002',true);
select is((select count(*)::integer from public.prospects),0,'usuario departamental no ve recursos sin asignar');
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub','60000000-0000-4000-8000-000000000001',true);
select lives_ok($$select public.assign_resource_department('a0000000-0000-4000-8000-000000000001','prospects',(select id from public.prospects limit 1),'b1000000-0000-4000-8000-000000000001')$$,'administrador asigna prospecto a departamento');
reset role;
set local role authenticated;
select set_config('request.jwt.claim.sub','60000000-0000-4000-8000-000000000002',true);
select is((select count(*)::integer from public.prospects),1,'miembro del departamento ve el prospecto asignado');
select ok(public.has_department_permission('crm.read','a0000000-0000-4000-8000-000000000001','b1000000-0000-4000-8000-000000000001'),'membresía conserva permiso crm en su departamento');
select ok(public.department_scope_allows('a0000000-0000-4000-8000-000000000001','prospects',(select id from public.prospects limit 1)),'RLS reconoce asignación departamental');
select finish();
rollback;
