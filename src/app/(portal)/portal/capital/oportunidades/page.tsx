import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { recordCapitalOpportunityInterest } from '@/modules/capital/marketplace/actions';

type Row = Record<string, unknown>;
const money = (value: unknown, currency: string) => new Intl.NumberFormat('es-PE', { style: 'currency', currency, minimumFractionDigits: 2 }).format(Number(value ?? 0));

export default async function PortalCapitalOpportunities({ searchParams }: { searchParams: Promise<Record<string, string | string[] | undefined>> }) {
  const query = await searchParams;
  const supabase = await createClient();
  const [{ data: { user } }, { data: enabled }, { data: verifiedInvestor }, { data: opportunities }, { data: interests }] = await Promise.all([
    supabase.auth.getUser(),
    supabase.rpc('capital_marketplace_is_enabled'),
    supabase.rpc('capital_marketplace_is_verified_investor'),
    supabase.rpc('list_capital_marketplace_listings'),
    supabase.from('capital_opportunity_interests').select('id,opportunity_id,version_id,amount,currency,status,created_at').order('created_at', { ascending: false }).limit(100),
  ]);
  if (!user) redirect('/acceso');
  const rows = (opportunities ?? []) as unknown as Row[];
  const ownInterests = (interests ?? []) as unknown as Row[];
  const myInterest = (versionId: string) => ownInterests.find((interest) => interest.version_id === versionId && interest.status === 'interested');

  return <section className="dashboard">
    <p className="eyebrow">PORTAL · CAPITAL</p><h1>Oportunidades hipotecarias</h1>
    <p className="description">Las fichas publicadas contienen información revisada. Manifestar interés registra una intención no vinculante; no reserva, compromete ni formaliza una inversión.</p>
    {query.error && <p className="error" role="alert">No se pudo registrar el interés. Verifica tu identidad, importe y la vigencia de la ficha.</p>}
    {query.interes && <p className="notice" role="status">Interés no vinculante registrado.</p>}
    {!verifiedInvestor && <section className="crm-panel"><h2>Verificación requerida</h2><p>El catálogo está disponible para inversionistas con identidad verificada.</p><a href="/portal">Ir a mi identidad de Capital</a></section>}
    {verifiedInvestor && !enabled && <section className="crm-panel"><h2>Catálogo deshabilitado</h2><p>Breicorp aún no habilitó la publicación. Tus datos no se usan para reservar ni formalizar participaciones.</p></section>}
    {verifiedInvestor && enabled && !rows.length && <section className="crm-panel"><p className="empty-state">No hay oportunidades publicadas en este momento.</p></section>}
    {verifiedInvestor && enabled && rows.map((version) => {
      const existing = myInterest(String(version.version_id));
      return <article className="crm-panel" key={String(version.version_id)}><header className="panel-heading"><div><p className="eyebrow">Versión {String(version.version)} · {String(version.public_region)}</p><h2>{String(version.public_title)}</h2></div><strong>{money(version.target_amount, String(version.currency))}</strong></header><p>{String(version.public_summary)}</p><p className="description">Objetivo: {money(version.target_amount, String(version.currency))} · Interés mínimo: {money(version.minimum_participation, String(version.currency))}</p><details><summary>Información de divulgación</summary><p>{String(version.disclosure)}</p></details>
        {existing ? <p className="notice" role="status">Tu interés no vinculante por {money(existing.amount, String(existing.currency))} quedó registrado. No reserva fondos.</p> : <form action={recordCapitalOpportunityInterest} className="auth-form service-mini"><input type="hidden" name="version_id" value={String(version.version_id)}/><input type="hidden" name="currency" value={String(version.currency)}/><label htmlFor={`interest-${String(version.version_id)}`}>Importe de interés no vinculante</label><input id={`interest-${String(version.version_id)}`} name="amount" type="number" min={String(version.minimum_participation)} max={String(version.target_amount)} step="0.01" required/><button>Manifestar interés</button></form>}
      </article>;
    })}
  </section>;
}
