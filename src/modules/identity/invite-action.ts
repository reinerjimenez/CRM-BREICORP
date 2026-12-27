'use server';
import { createClient as createAdminClient } from '@supabase/supabase-js';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { z } from 'zod';

const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export async function inviteAdvisor(formData: FormData) {
  const email = String(formData.get('email') ?? '').trim().toLowerCase();
  const roleId = String(formData.get('role_id') ?? '');
  const companyId = String(formData.get('company_id') ?? '');
  const departmentId = String(formData.get('department_id') ?? '') || null;
  if (!emailPattern.test(email) || email.length > 254 || !uuidPattern.test(roleId) || !uuidPattern.test(companyId) || (departmentId && !uuidPattern.test(departmentId))) redirect('/configuracion?error=datos');

  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { data: allowed } = await supabase.rpc('has_permission', { required_permission: 'identity.manage', target_company: companyId });
  if (!allowed) redirect('/configuracion?error=permiso');
  const { data: assurance } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
  if (assurance?.currentLevel !== 'aal2') redirect('/seguridad/mfa');
  const { data: role } = await supabase.from('roles').select('id').eq('id', roleId).maybeSingle();
  const { data: company } = await supabase.from('companies').select('id').eq('id', companyId).maybeSingle();
  if (!role || !company) redirect('/configuracion?error=alcance');
  if (user.email?.toLowerCase() === email) redirect('/configuracion?error=permiso');
  const { data: rolePermissions, error: permissionsError } = await supabase.from('role_permissions').select('permission').eq('role_id', roleId);
  if (permissionsError) redirect('/configuracion?error=permiso');
  const permissionChecks = await Promise.all((rolePermissions ?? []).map(({ permission }) =>
    supabase.rpc('has_permission', { required_permission: permission, target_company: companyId }),
  ));
  if (permissionChecks.some(({ data, error: permissionError }) => permissionError || data !== true)) redirect('/configuracion?error=permiso');
  if (departmentId) {
    const { data: department } = await supabase.from('departments').select('id').eq('id', departmentId).eq('company_id', companyId).maybeSingle();
    if (!department) redirect('/configuracion?error=alcance');
  }

  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const secret = process.env.SUPABASE_SECRET_KEY;
  if (!url || !secret) redirect('/configuracion?error=configuracion');
  const admin = createAdminClient(url, secret, { auth: { autoRefreshToken: false, persistSession: false } });
  const { data: invited, error } = await admin.auth.admin.inviteUserByEmail(email, { redirectTo: `${process.env.APP_BASE_URL ?? url}/auth/callback?next=/inicio` });
  if (error || !invited.user) redirect('/configuracion?error=invitacion');
  const { error: membershipError } = await admin.from('memberships').insert({ user_id: invited.user.id, company_id: companyId, department_id: departmentId, role_id: roleId, status: 'active' });
  if (membershipError) redirect('/configuracion?error=asignacion');
  const { error: auditError } = await admin.from('audit_events').insert({ actor_id: user.id, action: 'advisor.invited', target_type: 'profile', target_id: invited.user.id, company_id: companyId, details: { role_id: roleId, department_id: departmentId } });
  if (auditError) redirect('/configuracion?error=auditoria');
  redirect('/configuracion?invitado=1');
}

export async function assignDepartmentScope(formData: FormData) {
  const parsed = z.object({
    company: z.uuid(),
    department: z.uuid(),
    type: z.enum(['people', 'prospects', 'opportunities', 'activities', 'contracts', 'crm_tasks', 'finance_accounts', 'finance_operations', 'finance_obligations', 'budgets', 'documents']),
    resource: z.uuid(),
  }).safeParse({
    company: formData.get('company_id'), department: formData.get('department_id'),
    type: formData.get('resource_type'), resource: formData.get('resource_id'),
  });
  if (!parsed.success) redirect('/configuracion?error=alcance');
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { data: allowed } = await supabase.rpc('has_permission', {
    required_permission: 'identity.manage', target_company: parsed.data.company,
  });
  if (!allowed) redirect('/configuracion?error=permiso');
  const { error } = await supabase.rpc('assign_resource_department', {
    p_company: parsed.data.company, p_type: parsed.data.type,
    p_id: parsed.data.resource, p_department: parsed.data.department,
  });
  if (error) redirect('/configuracion?error=alcance');
  redirect('/configuracion?asignado=1');
}
