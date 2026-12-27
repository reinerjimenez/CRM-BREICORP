import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { assignDepartmentScope, inviteAdvisor } from '@/modules/identity/invite-action';

export default async function ConfigurationPage({ searchParams }: { searchParams: Promise<Record<string, string | string[] | undefined>> }) {
  const query = await searchParams;
  const supabase = await createClient();
  const { data: allowed } = await supabase.rpc('has_permission', { required_permission: 'identity.manage' });
  if (!allowed) redirect('/inicio');
  const [{ data: companies }, { data: roles }, { data: departments }] = await Promise.all([
    supabase.from('companies').select('id, name').order('name'),
    supabase.from('roles').select('id, name').order('name'),
    supabase.from('departments').select('id, name, company_id').order('name'),
  ]);
  return <section className="dashboard"><p className="eyebrow">ADMINISTRACIÓN</p><h1>Configuración</h1><p className="description">Invita personal y asigna su alcance inicial. Las cuentas nuevas no heredan expedientes.</p>
    {query.invitado && <p className="notice" role="status">Invitación enviada. La asignación queda registrada en auditoría.</p>}
    {query.asignado && <p className="notice" role="status">El recurso quedó asignado al departamento.</p>}
    {query.error && <p className="error" role="alert">No se pudo completar la invitación. Revisa los datos e inténtalo de nuevo.</p>}
    <form action={inviteAdvisor} className="auth-form invite-form"><label htmlFor="invite-email">Correo del asesor</label><input id="invite-email" name="email" type="email" maxLength={254} required/>
      <label htmlFor="company-id">Empresa</label><select id="company-id" name="company_id" required>{(companies ?? []).map((company) => <option key={company.id} value={company.id}>{company.name}</option>)}</select>
      <label htmlFor="role-id">Rol</label><select id="role-id" name="role_id" required>{(roles ?? []).map((role) => <option key={role.id} value={role.id}>{role.name}</option>)}</select>
      <button type="submit">Enviar invitación</button>
    </form>
    <section className="crm-panel"><h2>Asignar recurso a un departamento</h2>
      <form action={assignDepartmentScope} className="auth-form">
        <label>Empresa <select name="company_id" required>{(companies ?? []).map((company) => <option key={company.id} value={company.id}>{company.name}</option>)}</select></label>
        <label>Departamento <select name="department_id" required>{(departments ?? []).map((department) => <option key={department.id} value={department.id}>{department.name}</option>)}</select></label>
        <label>Tipo de recurso <select name="resource_type">{['people', 'prospects', 'opportunities', 'activities', 'contracts', 'crm_tasks', 'finance_accounts', 'finance_operations', 'finance_obligations', 'budgets', 'documents'].map((type) => <option key={type} value={type}>{type}</option>)}</select></label>
        <label>UUID del recurso <input name="resource_id" required /></label>
        <button>Asignar departamento</button>
      </form>
    </section>
  </section>;
}
