import { randomBytes } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { mkdirSync, readFileSync, renameSync, writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { createClient } from '@supabase/supabase-js';

const status = process.platform === 'win32'
  ? execFileSync('cmd.exe', ['/d', '/s', '/c', 'npm exec -- supabase status -o env'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] })
  : execFileSync('npm', ['exec', '--', 'supabase', 'status', '-o', 'env'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] });
const values = Object.fromEntries(status.split(/\r?\n/).map((line) => line.match(/^([A-Z_]+)="?([^\"]*?)"?$/)).filter(Boolean).map(([, key, value]) => [key, value]));
const url = values.API_URL;
const key = values.SECRET_KEY ?? values.SERVICE_ROLE_KEY;
const passwordOnly = process.argv.includes('--password-only');
if (!url || !['127.0.0.1', 'localhost'].includes(new URL(url).hostname) || !key) throw new Error('Bootstrap bloqueado: requiere Supabase local en localhost.');

const envPath = resolve('.env.local');
const currentEnv = readFileSync(envPath, 'utf8');
const appUrl = currentEnv.match(/^NEXT_PUBLIC_SUPABASE_URL=(.*)$/m)?.[1]?.trim();
if (!appUrl || !['127.0.0.1', 'localhost'].includes(new URL(appUrl).hostname)) throw new Error('Bootstrap bloqueado: .env.local no apunta a Supabase local.');
if (new URL(appUrl).port !== new URL(url).port) throw new Error('La aplicación y Supabase CLI apuntan a puertos distintos.');
if (!passwordOnly) {
writeFileSync(envPath, `${currentEnv.split(/\r?\n/).filter((line) => !line.startsWith('SUPABASE_SECRET_KEY=')).join('\n').trimEnd()}\nSUPABASE_SECRET_KEY=${key}\n`);
}

const admin = createClient(url, key, { auth: { autoRefreshToken: false, persistSession: false } });
const email = 'superadmin@breicorp.local';
const password = `${randomBytes(24).toString('base64url')}Aa1!`;
if (process.platform !== 'win32') throw new Error('El almacén de credenciales requiere DPAPI de Windows.');
const credentialsDirectory = resolve('.local-secrets');
mkdirSync(credentialsDirectory, { recursive: true });
const credentialsPath = resolve(credentialsDirectory, 'superadmin-password.dpapi');
const temporaryCredentialsPath = resolve(credentialsDirectory, `superadmin-password.${randomBytes(6).toString('hex')}.tmp`);
const escapedPath = temporaryCredentialsPath.replaceAll("'", "''");
const protectCommand = `$secret = [Console]::In.ReadToEnd(); $secure = ConvertTo-SecureString $secret -AsPlainText -Force; [IO.File]::WriteAllText('${escapedPath}', (ConvertFrom-SecureString $secure), [Text.UTF8Encoding]::new($false))`;
execFileSync('powershell.exe', ['-NoProfile', '-NonInteractive', '-Command', protectCommand], {
  input: password, encoding: 'utf8', stdio: ['pipe', 'ignore', 'pipe'],
});
const { data: lookup, error: lookupError } = await admin.auth.admin.listUsers({ page: 1, perPage: 1000 });
if (lookupError) throw new Error('No se pudo revisar la cuenta local.');
let user = lookup.users.find((candidate) => candidate.email?.toLowerCase() === email);
if (passwordOnly && !user) throw new Error('La cuenta superadmin local no existe.');
if (user) {
  const { error } = await admin.auth.admin.updateUserById(user.id, { password, email_confirm: true });
  if (error) throw new Error('No se pudo rotar la contraseña local.');
} else {
  const { data: created, error } = await admin.auth.admin.createUser({ email, password, email_confirm: true, user_metadata: { display_name: 'Administrador local' } });
  if (error || !created.user) throw new Error('No se pudo crear el usuario administrador local.');
  user = created.user;
}
renameSync(temporaryCredentialsPath, credentialsPath);
if (passwordOnly) {
  const client = createClient(url, values.PUBLISHABLE_KEY ?? values.ANON_KEY, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data, error } = await client.auth.signInWithPassword({ email, password });
  if (error || data.user?.id !== user.id) throw new Error('Contraseña cifrada guardada, pero el inicio de sesión no se pudo verificar.');
  await client.auth.signOut({ scope: 'local' });
  console.log('Contraseña guardada con DPAPI e inicio de sesión verificado.');
  process.exit(0);
}

const roleId = 'c0000000-0000-4000-8000-000000000001';
const { error: roleError } = await admin.from('roles').upsert({ id: roleId, code: 'local_superadmin', name: 'Superadministrador local' });
if (roleError) throw new Error('No se pudo preparar el rol local.');
const permissions = ['identity.manage', 'company.read', 'documents.read', 'audit.read', 'crm.create', 'crm.read', 'crm.manage', 'finance.read', 'finance.write', 'accounting.read', 'accounting.write', 'capital.read', 'capital.manage', 'saas.read', 'saas.manage', 'projects.read', 'projects.manage', 'services.read', 'services.manage'];
const { error: permissionError } = await admin.from('role_permissions').upsert(permissions.map((permission) => ({ role_id: roleId, permission })));
if (permissionError) throw new Error('No se pudieron preparar permisos locales.');
const { error: advisorRoleError } = await admin.from('roles').upsert({ id: 'c0000000-0000-4000-8000-000000000002', code: 'advisor_local', name: 'Asesor local (sin permisos globales)' });
if (advisorRoleError) throw new Error('No se pudo preparar el rol asesor local.');
const companyId = 'a0000000-0000-4000-8000-000000000001';
const accountRows = [
  { id: 'd0000000-0000-4000-8000-000000000001', company_id: companyId, name: 'Caja demo', account_type: 'cash', currency_code: 'PEN', opening_balance: 10000, current_balance: 10000 },
  { id: 'd0000000-0000-4000-8000-000000000002', company_id: companyId, name: 'Banco demo', account_type: 'bank', currency_code: 'PEN', opening_balance: 5000, current_balance: 5000 },
];
const { error: accountsError } = await admin.from('finance_accounts').upsert(accountRows, { onConflict: 'id', ignoreDuplicates: true });
if (accountsError) throw new Error('No se pudieron preparar cuentas ficticias.');
const categoryRows = [
  { id: 'e0000000-0000-4000-8000-000000000001', company_id: companyId, name: 'Gastos operativos demo', flow_type: 'expense' },
  { id: 'e0000000-0000-4000-8000-000000000002', company_id: companyId, name: 'Ingresos demo', flow_type: 'income' },
];
const { error: categoriesError } = await admin.from('finance_categories').upsert(categoryRows, { onConflict: 'id', ignoreDuplicates: true });
if (categoriesError) throw new Error('No se pudieron preparar categorías ficticias.');
const { error: budgetError } = await admin.from('budgets').upsert({ id: 'f0000000-0000-4000-8000-000000000001', company_id: companyId, name: 'Presupuesto demo', version: 1, starts_on: '2026-01-01', ends_on: '2026-12-31', status: 'active', created_by: user.id }, { onConflict: 'id', ignoreDuplicates: true });
if (budgetError) throw new Error('No se pudo preparar el presupuesto ficticio.');
const { error: budgetLineError } = await admin.from('budget_lines').upsert({ id: 'f0000000-0000-4000-8000-000000000002', budget_id: 'f0000000-0000-4000-8000-000000000001', company_id: companyId, category_id: categoryRows[0].id, planned_amount: 2500 }, { onConflict: 'id', ignoreDuplicates: true });
if (budgetLineError) throw new Error('No se pudo preparar la línea presupuestaria ficticia.');
const { data: membership } = await admin.from('memberships').select('id').eq('user_id', user.id).eq('role_id', roleId).maybeSingle();
if (!membership) {
  const { error: membershipError } = await admin.from('memberships').insert({ user_id: user.id, role_id: roleId, status: 'active' });
  if (membershipError) throw new Error('No se pudo asignar el rol local.');
  const { error: auditError } = await admin.from('audit_events').insert({ actor_id: user.id, action: 'local_admin.bootstrapped', target_type: 'profile', target_id: user.id });
  if (auditError) throw new Error('No se pudo registrar la auditoría local.');
}

console.log(`Cuenta local: ${email}`);
console.log('Contraseña local cifrada con DPAPI en .local-secrets/superadmin-password.dpapi.');
