begin;
select plan(26);
select has_table('public', 'profiles', 'profiles registra cuentas verificadas');
select has_table('public', 'roles', 'roles es un catálogo dinámico');
select has_table('public', 'role_permissions', 'role_permissions define permisos');
select has_table('public', 'memberships', 'memberships limita alcances');
select has_table('public', 'documents', 'documents registra metadatos privados');
select has_table('public', 'audit_events', 'audit_events conserva eventos');
select ok((select relrowsecurity from pg_class where oid = 'public.memberships'::regclass), 'RLS activo en memberships');
select ok((select relrowsecurity from pg_class where oid = 'public.documents'::regclass), 'RLS activo en documents');
select ok((select relrowsecurity from pg_class where oid = 'public.audit_events'::regclass), 'RLS activo en audit_events');
select ok(not has_table_privilege('anon', 'public.profiles', 'select'), 'anon no puede leer perfiles');
select ok(not has_table_privilege('authenticated', 'public.audit_events', 'update'), 'authenticated no puede modificar auditoría');
select ok((select not public.has_permission('identity.manage')), 'sin sesión no hay permisos administrativos');
select ok(not has_function_privilege('anon', 'public.has_permission(text,uuid,text,text,uuid)', 'execute'), 'anon no puede consultar permisos');
select ok(exists (select 1 from pg_trigger where tgrelid = 'public.role_permissions'::regclass and tgname = 'role_permissions_audit' and not tgisinternal), 'cambios de permisos generan auditoría');
insert into public.companies(id, name) values
  ('10000000-0000-4000-8000-000000000001', 'Empresa ficticia A'),
  ('10000000-0000-4000-8000-000000000002', 'Empresa ficticia B');
insert into auth.users(id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values
  ('20000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated', 'a@example.test', '', now(), '{}'::jsonb, '{}'::jsonb, now(), now()),
  ('20000000-0000-4000-8000-000000000002', 'authenticated', 'authenticated', 'owner@example.test', '', now(), '{}'::jsonb, '{}'::jsonb, now(), now());
insert into public.roles(id, code, name) values
  ('30000000-0000-4000-8000-000000000001', 'staff_test', 'Staff test'),
  ('30000000-0000-4000-8000-000000000002', 'owner_test', 'Owner test'),
  ('30000000-0000-4000-8000-000000000003', 'loan_test', 'Loan test');
insert into public.role_permissions(role_id, permission) values
  ('30000000-0000-4000-8000-000000000001', 'company.read'),
  ('30000000-0000-4000-8000-000000000002', 'company.read'),
  ('30000000-0000-4000-8000-000000000003', 'documents.read');
insert into public.memberships(user_id, company_id, role_id) values
  ('20000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001'),
  ('20000000-0000-4000-8000-000000000002', null, '30000000-0000-4000-8000-000000000002');
insert into public.memberships(user_id, company_id, taxpayer_id, resource_type, resource_id, role_id)
values ('20000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', '20123456789', 'loan', '40000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000003');
insert into public.documents(id, object_path, owner_id, company_id, taxpayer_id, resource_type, resource_id) values
  ('50000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000002/a.pdf', '20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', '20123456789', 'loan', '40000000-0000-4000-8000-000000000001'),
  ('50000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000002/b.pdf', '20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', '20123456789', 'loan', '40000000-0000-4000-8000-000000000002'),
  ('50000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000002/c.pdf', '20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', '20987654321', 'loan', '40000000-0000-4000-8000-000000000001');
insert into public.role_permissions(role_id, permission) values ('30000000-0000-4000-8000-000000000001', 'audit.read');
select is((select count(*)::integer from public.audit_events where action = 'permission.changed' and target_id = '30000000-0000-4000-8000-000000000001' and details->>'permission' = 'audit.read'), 1, 'un cambio de permiso genera auditoría');
set local role authenticated;
select set_config('request.jwt.claim.sub', '20000000-0000-4000-8000-000000000001', true);
select is((select count(*)::integer from public.companies where id in ('10000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000002')), 1, 'personal solo ve su empresa');
select is((select count(*)::integer from public.documents), 1, 'relación solo accede al expediente asignado');
select is((select count(*)::integer from public.documents where taxpayer_id = '20987654321'), 0, 'no accede a documentos de otro RUC');
select set_config('request.jwt.claim.sub', '20000000-0000-4000-8000-000000000002', true);
select is((select count(*)::integer from public.companies where id in ('10000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000002')), 2, 'propietario autorizado ve ambas empresas');
reset role;
update public.memberships set status = 'revoked', revoked_at = now()
where user_id = '20000000-0000-4000-8000-000000000001' and resource_id = '40000000-0000-4000-8000-000000000001';
select is((select count(*)::integer from public.audit_events where action = 'membership.updated' and details->>'status' = 'revoked'), 1, 'revocar una asignación registra auditoría');
set local role authenticated;
select set_config('request.jwt.claim.sub', '20000000-0000-4000-8000-000000000001', true);
select is((select count(*)::integer from public.documents), 0, 'una asignación revocada deja de acceder al expediente');
reset role;
update public.profiles set account_status = 'revoked' where id = '20000000-0000-4000-8000-000000000001';
select is((select count(*)::integer from public.audit_events where action = 'profile.status_changed' and target_id = '20000000-0000-4000-8000-000000000001'), 1, 'revocar una cuenta registra auditoría');
set local role authenticated;
select is((select count(*)::integer from public.companies where id in ('10000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000002')), 0, 'una cuenta revocada no conserva acceso');
reset role;
reset role;
insert into public.departments(id, company_id, name) values
 ('11000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','Área A'),
 ('11000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000001','Área B');
insert into public.memberships(user_id, company_id, department_id, role_id)
values ('20000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000001','11000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000001');
update public.memberships set status='revoked' where user_id='20000000-0000-4000-8000-000000000002' and department_id is null;
update public.profiles set account_status='active' where id='20000000-0000-4000-8000-000000000002';
set local role authenticated;
select set_config('request.jwt.claim.sub','20000000-0000-4000-8000-000000000002',true);
select is((select count(*) from public.departments), 1::bigint, 'membresía por área solo ve su departamento');
select ok(not public.has_department_permission('company.read','10000000-0000-4000-8000-000000000001','11000000-0000-4000-8000-000000000002'), 'otra área está denegada');
select ok(not public.has_permission('company.read','10000000-0000-4000-8000-000000000001'), 'membresía de área no se amplía a toda la empresa');
reset role;
select finish();
rollback;
