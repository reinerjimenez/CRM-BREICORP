import Link from 'next/link';
import { createClient } from '@/lib/supabase/server';
import { approveTaxBookFormat, approveTaxRegime, approveTaxRule, createTaxBookFormat, createTaxRegime, prepareTaxBook, prepareTaxWorkpaper, recordTaxFiling, saveTaxRule } from '@/modules/accounting/tax/actions';

type Search = Record<string, string | string[] | undefined>;

export default async function TaxWorkspace({ searchParams }: { searchParams: Promise<Search> }) {
  const query = await searchParams;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  const { data: taxpayers, error } = await supabase.from('accounting_taxpayers').select('id,taxpayer_id,legal_name,company_id').eq('active', true).order('legal_name');
  if (error) return <section className="dashboard"><h1>Libros e impuestos</h1><p role="alert">No se pudo consultar el alcance tributario.</p></section>;
  const taxpayer = taxpayers?.find((row) => row.id === query.taxpayer) ?? taxpayers?.[0];
  const [{ data: periods }, { data: regimes }, { data: rules }, { data: filings }, { data: workpapers }, { data: formats }, { data: books }, { data: canWrite }, { data: canApprove }, { data: canManageFormats }, aal] = taxpayer ? await Promise.all([
    supabase.from('accounting_periods').select('id,starts_on,ends_on,status').eq('taxpayer_id', taxpayer.id).order('starts_on', { ascending: false }),
    supabase.from('accounting_tax_regime_versions').select('id,regime_code,regime_name,valid_from,valid_until,source_reference,status,created_by').eq('taxpayer_id', taxpayer.id).order('valid_from', { ascending: false }),
    supabase.from('accounting_tax_rule_versions').select('id,regime_id,rule_code,rule_name,valid_from,valid_until,source_reference,parameters,required_parameters,status,created_by').eq('taxpayer_id', taxpayer.id).order('valid_from', { ascending: false }),
    supabase.from('accounting_tax_filings').select('id,period_id,filing_code,evidence_reference,filed_at,payment_reference,paid_at').eq('taxpayer_id', taxpayer.id).order('filed_at', { ascending: false }),
    supabase.from('accounting_tax_workpapers').select('id,period_id,rule_id,base_amount,rate,tax_amount,created_at').eq('taxpayer_id', taxpayer.id).order('created_at', { ascending: false }),
    supabase.from('accounting_tax_book_formats').select('id,book_code,version,source_reference,approved,created_by,format_definition').order('book_code'),
    supabase.from('accounting_tax_book_exports').select('id,period_id,format_id,created_at').eq('taxpayer_id', taxpayer.id).order('created_at', { ascending: false }),
    supabase.rpc('has_permission', { required_permission: 'accounting.write', target_company: taxpayer.company_id, target_taxpayer: taxpayer.taxpayer_id }),
    supabase.rpc('has_permission', { required_permission: 'identity.manage', target_company: taxpayer.company_id, target_taxpayer: taxpayer.taxpayer_id }),
    supabase.rpc('has_permission', { required_permission: 'identity.manage' }),
    supabase.auth.mfa.getAuthenticatorAssuranceLevel(),
  ]) : [{ data: [] }, { data: [] }, { data: [] }, { data: [] }, { data: [] }, { data: [] }, { data: [] }, { data: false }, { data: false }, { data: false }, null];
  const verified = aal?.data?.currentLevel === 'aal2';
  const writable = Boolean(canWrite && verified);
  const approvedRegimes = (regimes ?? []).filter((regime) => regime.status === 'approved');
  const approved = (rules ?? []).filter((rule) => rule.status === 'approved' && approvedRegimes.some((regime) => regime.id === rule.regime_id));
  const approvedFormats = (formats ?? []).filter((format) => format.approved);
  const openPeriods = (periods ?? []).filter((period) => period.status === 'open');
  const notice = query.error ? (query.error === 'permiso' ? 'Requiere permiso contable y verificación en dos pasos.' : 'No se pudo completar la operación; revisa las reglas y el periodo.') : null;

  return <section className="dashboard">
    <p className="eyebrow">CONTABILIDAD · E3-T3</p><h1>Libros e impuestos</h1>
    <p className="description">Reglas configurables por fuente y vigencia. La presentación se registra solo con evidencia manual.</p>
    <p><Link href="/contabilidad">Volver a Contabilidad</Link></p>
    {notice && <p role="alert" className="error">{notice}</p>}
    {query.guardado && <p role="status" className="notice">Regla guardada como borrador.</p>}
    {query.aprobada && <p role="status" className="notice">Regla aprobada.</p>}
    {query.regimen && <p role="status" className="notice">Régimen guardado como borrador.</p>}
    {query.regimen_aprobado && <p role="status" className="notice">Régimen aprobado.</p>}
    {query.formato && <p role="status" className="notice">Formato guardado como borrador.</p>}
    {query.formato_aprobado && <p role="status" className="notice">Formato aprobado.</p>}
    {query.constancia && <p role="status" className="notice">Constancia manual registrada.</p>}
    {query.papel && <p role="status" className="notice">Papel de trabajo preparado con la regla aprobada.</p>}
    {query.libro && <p role="status" className="notice">Libro exportable preparado.</p>}
    {taxpayer ? <>
      <section className="crm-panel"><form method="get" className="accounting-filter"><label>RUC<select name="taxpayer" defaultValue={taxpayer.id}>{taxpayers?.map((t) => <option key={t.id} value={t.id}>{t.legal_name} · {t.taxpayer_id}</option>)}</select></label><button>Consultar RUC</button></form></section>
      {writable && <section className="crm-panel"><h2>Régimen tributario por vigencia</h2><p>Registra la fuente que sustenta el régimen del RUC. Una segunda persona con permisos debe aprobarlo.</p>
        <form action={createTaxRegime} className="auth-form accounting-form"><input type="hidden" name="taxpayer_id" value={taxpayer.id}/>
          <label>Régimen<select name="regime_code"><option value="NRUS">Nuevo RUS</option><option value="RER">RER</option><option value="RMT">RMT</option><option value="RG">Régimen General</option><option value="OTHER">Otro</option></select></label>
          <label>Nombre configurado<input name="regime_name" minLength={2} maxLength={120} required/></label><label>Vigente desde<input type="date" name="valid_from" required/></label><label>Vigente hasta<input type="date" name="valid_until"/></label><label>Fuente revisada<input name="source_reference" minLength={3} maxLength={240} required/></label><button>Guardar régimen en borrador</button>
        </form>
      </section>}
      {!!regimes?.length && <section className="crm-panel"><h2>Regímenes y aprobación</h2><div className="crm-list">{regimes.map((r) => <article className="accounting-entry" key={r.id}><div><strong>{r.regime_code} · {r.regime_name}</strong><p>{r.valid_from} a {r.valid_until ?? 'sin fin'} · {r.source_reference} · {r.status}</p></div>{canApprove && verified && writable && r.status === 'draft' && r.created_by !== user?.id && <form action={approveTaxRegime}><input type="hidden" name="taxpayer_id" value={taxpayer.id}/><input type="hidden" name="regime_id" value={r.id}/><button>Aprobar régimen</button></form>}</article>)}</div></section>}
      {writable && <section className="crm-panel"><h2>Configurar regla versionada</h2><p>La referencia debe identificar la fuente revisada. Los parámetros se guardan como JSON y no se activan hasta aprobación independiente.</p>
        <form action={saveTaxRule} className="auth-form accounting-form"><input type="hidden" name="taxpayer_id" value={taxpayer.id}/>
          <label>Régimen aprobado<select name="regime_id" required>{approvedRegimes.map((r) => <option key={r.id} value={r.id}>{r.regime_code} · {r.regime_name} · {r.valid_from}</option>)}</select></label>
          <label>Código<input name="rule_code" pattern="[a-z][a-z0-9_.-]{1,79}" required/></label><label>Nombre<input name="rule_name" minLength={2} maxLength={160} required/></label>
          <label>Vigente desde<input name="valid_from" type="date" required/></label><label>Vigente hasta (opcional)<input name="valid_until" type="date"/></label>
          <label>Referencia de fuente<input name="source_reference" minLength={3} maxLength={240} required/></label>
          <label>Parámetros JSON<input name="parameters" placeholder='{"rate": 0}' required/></label>
          <label>Parámetros obligatorios separados por coma<input name="required_parameters" placeholder="rate"/></label><button>Guardar borrador</button>
        </form>
      </section>}
      <section className="crm-panel"><h2>Reglas y aprobaciones</h2>{!rules?.length ? <p className="empty-state">No hay reglas registradas.</p> : <div className="crm-list">{rules.map((rule) => <article className="accounting-entry" key={rule.id}><div><strong>{rule.rule_code} · {rule.rule_name}</strong><p>{rule.valid_from} a {rule.valid_until ?? 'sin fin'} · {rule.source_reference} · {rule.status}</p></div>{writable && canApprove && verified && rule.status === 'draft' && rule.created_by !== user?.id && <form action={approveTaxRule}><input type="hidden" name="taxpayer_id" value={taxpayer.id}/><input type="hidden" name="rule_id" value={rule.id}/><button>Aprobar regla</button></form>}</article>)}</div>}</section>
      {canManageFormats && verified && <section className="crm-panel"><h2>Formato de libro versionado</h2><p>Registra la definición y su fuente; una segunda persona debe aprobarla. Sin definición aprobada, el libro no se exporta.</p><form action={createTaxBookFormat} className="auth-form accounting-form"><input type="hidden" name="taxpayer_id" value={taxpayer.id}/><label>Código<input name="book_code" minLength={2} maxLength={60} required/></label><label>Versión<input name="version" minLength={1} maxLength={40} required/></label><label>Referencia oficial revisada<input name="source_reference" minLength={3} maxLength={240} required/></label><label>Columnas JSON permitidas<input name="columns" defaultValue='["date","entry_id","memo","account","name","description","debit","credit"]' required/></label><button>Guardar formato en borrador</button></form>
        {!!formats?.length && <div className="crm-list">{formats.map((f) => <article className="accounting-entry" key={f.id}><div><strong>{f.book_code} · {f.version}</strong><p>{f.source_reference} · {f.approved ? 'Aprobado' : 'Borrador'}</p></div>{!f.approved && f.created_by !== user?.id && <form action={approveTaxBookFormat}><input type="hidden" name="taxpayer_id" value={taxpayer.id}/><input type="hidden" name="format_id" value={f.id}/><button>Aprobar formato</button></form>}</article>)}</div>}
      </section>}
      {writable && openPeriods.length > 0 && approved.length > 0 && <section className="crm-panel"><h2>Papel de trabajo</h2><p>Se calcula solo con régimen y regla aprobados vigentes en el periodo seleccionado.</p><form action={prepareTaxWorkpaper} className="accounting-filter"><input type="hidden" name="taxpayer_id" value={taxpayer.id}/><label>Periodo<select name="period_id">{openPeriods.map((p) => <option key={p.id} value={p.id}>{p.starts_on} – {p.ends_on}</option>)}</select></label><label>Régimen<select name="regime_id">{approvedRegimes.map((r) => <option key={r.id} value={r.id}>{r.regime_code} · {r.regime_name}</option>)}</select></label><label>Regla<select name="rule_code">{approved.map((r) => <option key={r.id} value={r.rule_code}>{approvedRegimes.find((g) => g.id === r.regime_id)?.regime_code} · {r.rule_code} · {r.rule_name}</option>)}</select></label><label>Base ingresada<input name="base_amount" type="number" min="0" step="0.01" required/></label><button>Preparar cálculo revisable</button></form></section>}
      {!!workpapers?.length && <section className="crm-panel"><h2>Papeles de trabajo</h2><div className="crm-list">{workpapers.map((w) => <p className="campaign-row" key={w.id}>Periodo {periods?.find((p) => p.id === w.period_id)?.starts_on} · Base {w.base_amount} · Tasa configurada {w.rate}% · Resultado {w.tax_amount}</p>)}</div></section>}
      {writable && !!approvedFormats.length && !!periods?.some((p) => p.status === 'closed') && <section className="crm-panel"><h2>Generar libro con formato aprobado</h2><form action={prepareTaxBook} className="accounting-filter"><input type="hidden" name="taxpayer_id" value={taxpayer.id}/><label>Periodo cerrado<select name="period_id">{periods.filter((p) => p.status === 'closed').map((p) => <option key={p.id} value={p.id}>{p.starts_on} – {p.ends_on}</option>)}</select></label><label>Formato y versión<select name="format_id">{approvedFormats.map((f) => <option key={f.id} value={f.id}>{f.book_code} · {f.version} · {f.source_reference}</option>)}</select></label><button>Preparar libro</button></form></section>}
      {!!books?.length && <section className="crm-panel"><h2>Libros preparados</h2><div className="crm-list">{books.map((book) => { const format = formats?.find((f) => f.id === book.format_id); return <p className="campaign-row" key={book.id}>Periodo {periods?.find((p) => p.id === book.period_id)?.starts_on} · {format?.book_code ?? 'Formato'} {format?.version ?? ''} · <Link href={`/api/accounting/tax-books/${book.id}`}>Descargar CSV</Link></p>; })}</div></section>}
      {writable && <section className="crm-panel"><h2>Constancia de presentación y pago manual</h2><form action={recordTaxFiling} className="auth-form accounting-form"><input type="hidden" name="taxpayer_id" value={taxpayer.id}/>
        <label>Periodo<select name="period_id" required>{periods?.map((p) => <option key={p.id} value={p.id}>{p.starts_on} – {p.ends_on}</option>)}</select></label>
        <label>Libro/declaración<input name="filing_code" minLength={2} maxLength={80} required/></label><label>Referencia de constancia<input name="evidence_reference" minLength={3} maxLength={240} required/></label>
        <label>Fecha de presentación<input name="filed_at" type="datetime-local" required/></label><label>Referencia de pago (opcional)<input name="payment_reference" maxLength={120}/></label><label>Fecha de pago (opcional)<input name="paid_at" type="datetime-local"/></label><button>Registrar evidencia manual</button></form></section>}
      <section className="crm-panel"><h2>Constancias registradas</h2>{!filings?.length ? <p className="empty-state">No hay constancias manuales; ningún periodo figura como presentado.</p> : filings.map((f) => <p className="campaign-row" key={f.id}>{f.filing_code} · {f.evidence_reference} · {new Date(f.filed_at).toLocaleString('es-PE')} · {f.paid_at ? 'Pago registrado' : 'Sin pago registrado'}</p>)}</section>
    </> : <p className="empty-state">No tienes RUC contables autorizados.</p>}
  </section>;
}
