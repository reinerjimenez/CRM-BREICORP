import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

type CommissionSnapshot = { results?: { advisor_commission?: number | string } };
type AssignedApplication = {
  id: string;
  currency: string;
  status: string;
  requested_principal: number | string;
  loan_application_proposals: Array<{ id: string; version: number; status: string; terms_snapshot: CommissionSnapshot }>;
};
const money = (amount: number, currency: string) => new Intl.NumberFormat('es-PE', { style: 'currency', currency, minimumFractionDigits: 2 }).format(amount);

export default async function CapitalCommissionsPage() {
  const supabase = await createClient();
  const [{ data: { user } }, { data: canRead }, { data: canManage }, { data: assignedWork }] = await Promise.all([
    supabase.auth.getUser(),
    supabase.rpc('has_permission', { required_permission: 'capital.read' }),
    supabase.rpc('has_permission', { required_permission: 'capital.manage' }),
    supabase.rpc('has_assigned_capital_work'),
  ]);
  if (!user) redirect('/acceso');
  if (!canRead && !canManage && !assignedWork) return <section className="dashboard"><h1>Comisiones de Capital</h1><p className="empty-state">Tu perfil no tiene acceso a comisiones asignadas.</p></section>;

  const { data, error } = await supabase.from('loan_applications')
    .select('id,currency,status,requested_principal,loan_application_proposals(id,version,status,terms_snapshot)')
    .eq('assigned_to', user.id).in('status', ['proposal', 'approved', 'formalization', 'formalized'])
    .order('updated_at', { ascending: false }).limit(250);
  if (error) return <section className="dashboard"><h1>Comisiones de Capital</h1><p className="error">No se pudieron cargar las comisiones asignadas. Intenta de nuevo o contacta a soporte.</p></section>;

  const commissions = ((data ?? []) as AssignedApplication[]).flatMap((application) => application.loan_application_proposals
    .filter((proposal) => proposal.status === 'approved')
    .map((proposal) => ({ applicationId: application.id, currency: application.currency, principal: Number(application.requested_principal), applicationStatus: application.status, proposalVersion: proposal.version, amount: Number(proposal.terms_snapshot?.results?.advisor_commission ?? 0) }))
    .filter((commission) => Number.isFinite(commission.amount) && commission.amount > 0));
  const totalByCurrency = commissions.reduce<Record<string, number>>((totals, commission) => {
    totals[commission.currency] = (totals[commission.currency] ?? 0) + commission.amount;
    return totals;
  }, {});

  return <section className="dashboard">
    <p className="eyebrow">CAPITAL · ASIGNACIONES</p>
    <h1>Comisiones de Capital</h1>
    <p className="description">Importes congelados en propuestas aprobadas de expedientes asignados a tu usuario. Son referencias contractuales; esta pantalla no registra liquidaciones ni pagos.</p>
    <div className="metric-grid">{Object.entries(totalByCurrency).map(([currency, amount]) => <article className="metric-card" key={currency}><span>Total en propuestas aprobadas</span><strong>{money(amount, currency)}</strong><small>{currency}</small></article>)}</div>
    {!commissions.length ? <section className="crm-panel"><p className="empty-state">No hay comisiones en propuestas aprobadas de tus expedientes asignados.</p></section> : <section className="crm-panel"><div className="accounting-table-wrap"><table className="accounting-table"><thead><tr><th>Expediente</th><th>Estado</th><th>Principal</th><th>Propuesta</th><th>Comisión asesor</th></tr></thead><tbody>
      {commissions.map((commission) => <tr key={`${commission.applicationId}-${commission.proposalVersion}`}><td>{commission.applicationId.slice(0, 8)}</td><td>{commission.applicationStatus}</td><td>{money(commission.principal, commission.currency)}</td><td>Versión {commission.proposalVersion} · aprobada</td><td>{money(commission.amount, commission.currency)}</td></tr>)}
    </tbody></table></div></section>}
  </section>;
}
