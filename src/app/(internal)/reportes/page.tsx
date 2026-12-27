import Link from 'next/link';
import { createClient } from '@/lib/supabase/server';
import { reportFilterSchema } from '@/modules/reports/contracts';
import { buildReportSnapshot } from '@/modules/reports/data';

const money = (value: number) => `PEN ${value.toLocaleString('es-PE', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`;
const currencies = (value: { PEN: number; USD: number }) => `PEN ${value.PEN.toLocaleString('es-PE', { minimumFractionDigits: 2, maximumFractionDigits: 2 })} · USD ${value.USD.toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`;
const limaDate = () => {
  const parts = new Intl.DateTimeFormat('en-US', { timeZone: 'America/Lima', year: 'numeric', month: '2-digit', day: '2-digit' }).formatToParts(new Date());
  const part = (type: string) => parts.find((item) => item.type === type)?.value ?? '';
  return `${part('year')}-${part('month')}-${part('day')}`;
};

export default async function ReportsPage({ searchParams }: { searchParams: Promise<Record<string, string | string[] | undefined>> }) {
  const query = await searchParams;
  const today = limaDate();
  const monthStart = `${today.slice(0, 7)}-01`;
  const value = (key: string) => typeof query[key] === 'string' ? query[key] as string : undefined;
  const parsed = reportFilterSchema.safeParse({ from: value('from') ?? monthStart, to: value('to') ?? today, company: value('company') || undefined, department: value('department') || undefined });
  const supabase = await createClient();
  const { data: companies } = await supabase.from('companies').select('id,name').eq('status', 'active').order('name').limit(100);
  const company = parsed.success ? parsed.data.company ?? value('company') : value('company');
  const { data: departments } = company ? await supabase.from('departments').select('id,name').eq('company_id', company).order('name').limit(100) : { data: [] };
  let taxpayerQuery = supabase.from('accounting_taxpayers').select('id,taxpayer_id,legal_name,company_id').eq('active', true).eq('is_internal', true).order('legal_name').limit(100);
  if (company) taxpayerQuery = taxpayerQuery.eq('company_id', company);
  const { data: taxpayers } = await taxpayerQuery;
  let report = null;
  let errorMessage = '';
  if (parsed.success) {
    try {
      const { data: { user } } = await supabase.auth.getUser();
      if (!user) errorMessage = 'Vuelve a iniciar sesión para consultar el reporte.';
      else {
        const assurance = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
        if (assurance.data?.currentLevel !== 'aal2') errorMessage = 'Completa la verificación en dos pasos para consultar los reportes.';
        else report = await buildReportSnapshot(supabase, user.id, parsed.data);
      }
    } catch {
      errorMessage = 'No fue posible cargar todos los datos permitidos. Ajusta los filtros o intenta de nuevo.';
    }
  } else errorMessage = 'El periodo debe ser válido y no puede superar 366 días.';
  const from = parsed.success ? parsed.data.from : monthStart;
  const to = parsed.success ? parsed.data.to : today;
  const params = new URLSearchParams({ from, to });
  if (company) params.set('company', company);
  if (value('department')) params.set('department', value('department')!);
  if (value('taxpayer')) params.set('taxpayer', value('taxpayer')!);
  const reportUrl = `/api/reports/resumen?${params.toString()}`;

  return <section className="dashboard">
    <p className="eyebrow">GESTIÓN · DATOS ACTUALIZADOS</p>
    <h1>Reportes y alertas</h1>
    <p className="description">Indicadores conectados con Contabilidad, Comercial, Capital y Servicios. Cada consulta respeta tus permisos y los datos contables se leen por contribuyente autorizado.</p>
    <form className="crm-panel auth-form report-filters" method="get" aria-label="Filtros del reporte">
      <label htmlFor="report-from">Desde</label><input id="report-from" name="from" type="date" defaultValue={from} required/>
      <label htmlFor="report-to">Hasta</label><input id="report-to" name="to" type="date" defaultValue={to} required/>
      <label htmlFor="report-company">Empresa</label><select id="report-company" name="company" defaultValue={company ?? ''}><option value="">Todas las permitidas</option>{(companies ?? []).map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}</select>
      <label htmlFor="report-department">Área</label><select id="report-department" name="department" defaultValue={value('department') ?? ''}><option value="">Todas las áreas permitidas</option>{(departments ?? []).map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}</select>
      <label htmlFor="report-taxpayer">RUC contable</label><select id="report-taxpayer" name="taxpayer" defaultValue={value('taxpayer') ?? ''}><option value="">Consolidado de RUC propios permitidos</option>{(taxpayers ?? []).map((item) => <option key={item.id} value={item.id}>{item.legal_name} · {item.taxpayer_id}</option>)}</select>
      <button type="submit">Aplicar filtros</button>
    </form>
    {errorMessage && <p className="error" role="alert">{errorMessage}</p>}
    {report && <>
      <nav aria-label="Exportar reporte" className="report-downloads"><a href={`${reportUrl}&format=xlsx`}>Descargar Excel</a><a href={`${reportUrl}&format=pdf`}>Descargar PDF</a></nav>
      <div className="finance-grid report-grid">
        <article className="finance-balance"><p>Ingresos Breicorp</p><strong>{currencies(report.financial.income)}</strong><span>Contabilidad por RUC elegido o consolidado permitido y margen propio de cobranza Capital</span></article>
        <article className="finance-balance"><p>Gastos contabilizados</p><strong>{currencies(report.financial.expenses)}</strong><span>Asientos contabilizados del periodo</span></article>
        <article className="finance-balance"><p>Resultado operativo</p><strong>{currencies(report.financial.operatingResult)}</strong><span>Ingresos menos gastos contables</span></article>
        <article className="finance-balance"><p>Clientes y prospectos</p><strong>{report.commercial.clients} · {report.commercial.prospects}</strong><span>{report.commercial.won} oportunidades ganadas</span></article>
        <article className="finance-balance"><p>Campañas</p><strong>{report.commercial.campaigns}</strong><span>{money(report.commercial.campaignCost)} de costo registrado</span></article>
        <article className="finance-balance"><p>Cartera activa</p><strong>{currencies(report.capital.activePortfolio)}</strong><span>{report.capital.placements} créditos colocados en el periodo</span></article>
        <article className="finance-balance"><p>Capital de inversionistas</p><strong>{currencies(report.capital.investedCapital)}</strong><span>Saldos agregados; sin exponer participantes</span></article>
        <article className="finance-balance"><p>Mora vencida</p><strong>{currencies(report.capital.overdueAmount)}</strong><span>Saldo pendiente después de imputar pagos</span></article>
        <article className="finance-balance"><p>Proyectos y tareas</p><strong>{report.services.activeProjects} · {report.services.openTasks}</strong><span>Productividad {report.services.productivity}%</span></article>
        <article className="finance-balance"><p>Anticipos por recuperar</p><strong>{currencies(report.advances.pendingRecovery)}</strong><span>Recuperado {currencies(report.advances.recovered)}</span></article>
        <article className="finance-balance"><p>Comisiones de asesor</p><strong>{currencies(report.capital.commissions)}</strong><span>Referencia contractual disponible al usuario</span></article>
      </div>
      <section className="crm-panel report-alerts"><h2>Alertas asignadas a ti</h2><p className="description">Obligaciones pendientes, tareas vencidas o próximas y renovaciones accesibles. Las fuentes se identifican de forma única para evitar duplicados.</p>
        {!report.alerts.length ? <p className="empty-state">No hay alertas asignadas en este periodo.</p> : <div className="crm-list">{report.alerts.map((alert) => <article className="campaign-row" key={`${alert.source}:${alert.id}`}><strong>{alert.title}</strong><span>{alert.source.replace('_', ' ')} · {alert.status} · vence {alert.dueOn}{alert.amount === null ? '' : ` · ${money(alert.amount)}`} · {alert.responsible}</span></article>)}</div>}
      </section>
      <p className="description">Generado {new Date(report.generatedAt).toLocaleString('es-PE', { timeZone: 'America/Lima' })}. Los fondos de inversionistas y la recuperación de anticipos no se presentan como ingreso de Breicorp.</p>
    </>}
    {!companies?.length && <p className="description">El selector de empresa mostrará únicamente las empresas visibles según tus permisos. El reporte puede ejecutarse con el alcance disponible aunque no aparezca una opción.</p>}
    <p><Link href="/inicio">Volver a inicio</Link></p>
  </section>;
}
