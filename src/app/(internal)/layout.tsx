import Link from 'next/link';
import type { ReactNode } from 'react';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { signOut } from '@/modules/identity/actions';

export default async function InternalLayout({ children }: { children: ReactNode }) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { data: profile } = await supabase.from('profiles').select('account_status, display_name').eq('id', user.id).maybeSingle();
  if (profile?.account_status !== 'active') { await supabase.auth.signOut(); redirect('/acceso?error=cuenta'); }
  const [{ data: identityPrivileged }, { data: financePrivileged }, { data: crmPrivileged }, { data: accountingPrivileged }, { data: canReadCrm }, { data: canReadFinance }, { data: globalAccountingRead }, { data: visibleTaxpayer }, { data: canReadCapital }, { data: capitalPrivileged }, { data: canReadSaas }, { data: saasPrivileged }, { data: projectsPrivileged }, { data: servicesPrivileged }, { data: visibleProjects }, { data: visibleServices }, { data: assignedCapitalWork }] = await Promise.all([
    supabase.rpc('has_permission', { required_permission: 'identity.manage' }),
    supabase.rpc('has_permission', { required_permission: 'finance.write' }),
    supabase.rpc('has_permission', { required_permission: 'crm.manage' }),
    supabase.rpc('has_permission', { required_permission: 'accounting.write' }),
    supabase.rpc('has_permission', { required_permission: 'crm.read' }),
    supabase.rpc('has_permission', { required_permission: 'finance.read' }),
    supabase.rpc('has_permission', { required_permission: 'accounting.read' }),
    supabase.from('accounting_taxpayers').select('id').eq('active', true).limit(1),
    supabase.rpc('has_permission', { required_permission: 'capital.read' }),
    supabase.rpc('has_permission', { required_permission: 'capital.manage' }),
    supabase.rpc('has_permission', { required_permission: 'saas.read' }),
    supabase.rpc('has_permission', { required_permission: 'saas.manage' }),
    supabase.rpc('has_permission', { required_permission: 'projects.manage' }),
    supabase.rpc('has_permission', { required_permission: 'services.manage' }),
    supabase.rpc('list_service_companies', { p_type: 'digital_project' }),
    supabase.rpc('list_service_companies', { p_type: 'professional' }),
    supabase.rpc('has_assigned_capital_work'),
  ]);
  const canReadAccounting = globalAccountingRead || Boolean(visibleTaxpayer?.length);
  const showProjects = Boolean(projectsPrivileged || visibleProjects?.length);
  const showServices = Boolean(servicesPrivileged || visibleServices?.length);
  const privileged = identityPrivileged || financePrivileged || crmPrivileged || accountingPrivileged || capitalPrivileged || saasPrivileged || projectsPrivileged || servicesPrivileged || assignedCapitalWork;
  if (privileged) {
    const { data: assurance } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
    if (assurance?.currentLevel !== 'aal2') redirect('/seguridad/mfa');
  }
  return <div className="app-shell">
    <aside className="sidebar"><Link className="brand" href="/inicio">BREICORP</Link><p>GESTIÓN</p>
      <nav aria-label="Navegación principal">
        <Link href="/inicio">Inicio</Link>
        {canReadCrm && <Link href="/comercial">Comercial</Link>}
        {canReadFinance && <Link href="/finanzas">Finanzas</Link>}
        {(canReadAccounting || canReadFinance || canReadCrm || canReadCapital || canReadSaas || showProjects || showServices) && <Link href="/reportes">Reportes y alertas</Link>}
        {canReadAccounting && <Link href="/contabilidad">Contabilidad</Link>}
        {(canReadCapital || capitalPrivileged || assignedCapitalWork) && <><Link href="/capital/expedientes">Expedientes</Link><Link href="/capital/creditos">Créditos</Link><Link href="/capital/comisiones">Comisiones</Link><Link href="/capital/oportunidades">Oportunidades</Link></>}
        {(canReadCapital || capitalPrivileged) && <><Link href="/capital/simulador">Capital</Link><Link href="/capital/cobranzas">Cobranzas</Link></>}
        {(identityPrivileged || capitalPrivileged) && <Link href="/capital/identidades">Portal Capital · revisiones</Link>}
        {(canReadSaas || saasPrivileged) && <Link href="/saas">SaaS y soporte</Link>}
        {showProjects && <Link href="/proyectos">Proyectos digitales</Link>}
        {showServices && <Link href="/servicios">Servicios profesionales</Link>}
        {privileged && <Link href="/configuracion">Configuración</Link>}
      </nav>
      <form action={signOut}><button className="signout">Cerrar sesión</button></form>
    </aside>
    <div className="app-content"><header className="topbar">{profile?.display_name || user.email}</header><main>{children}</main></div>
  </div>;
}
