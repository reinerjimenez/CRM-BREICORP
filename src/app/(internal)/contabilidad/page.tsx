import { randomUUID } from 'node:crypto';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { closeAccountingPeriod, postAccountingDraft, postFinanceOperation, prepareAccountingProvision, prepareAssetDepreciation, prepareManualAdjustment, registerAccountingDocument, reopenAccountingPeriod, reverseAccountingEntry } from '@/modules/accounting/actions';
import { BankReconciliation, DocumentReview } from '@/modules/accounting/review-panels';

type Search = Record<string, string | string[] | undefined>;
type JournalLine = {
  id: string;
  journal_entry_id: string;
  description: string;
  debit: number;
  credit: number;
  accounting_accounts: { code: string; name: string } | null;
};

export default async function AccountingPage({ searchParams }: { searchParams: Promise<Search> }) {
  const query = await searchParams;
  const supabase = await createClient();
  const [{ data: allowed }, { data: taxpayers, error: taxpayerError }] = await Promise.all([
    supabase.rpc('has_permission', { required_permission: 'accounting.read' }),
    supabase.from('accounting_taxpayers').select('id, taxpayer_id, legal_name, company_id, is_internal').eq('active', true).order('legal_name'),
  ]);
  if (!allowed && !taxpayers?.length && !taxpayerError) redirect('/inicio');
  const selectedId = typeof query.taxpayer === 'string' && taxpayers?.some((item) => item.id === query.taxpayer)
    ? query.taxpayer : taxpayers?.[0]?.id;
  const selected = taxpayers?.find((item) => item.id === selectedId);
  const [{ data: periods }, { data: charts }, { data: assets }, { data: dimensions }] = selected ? await Promise.all([
    supabase.from('accounting_periods').select('id, starts_on, ends_on, status').eq('taxpayer_id', selected.id).order('starts_on', { ascending: false }),
    supabase.from('accounting_chart_versions').select('id, version, valid_from, valid_until').eq('taxpayer_id', selected.id).eq('status', 'active').order('valid_from', { ascending: false }),
    supabase.from('accounting_fixed_assets').select('id, name, cost, accumulated_depreciation, useful_life_months').eq('taxpayer_id', selected.id).eq('active', true).order('name'),
    supabase.from('accounting_dimensions').select('id, name').eq('taxpayer_id', selected.id).eq('active', true).order('name'),
  ]) : [{ data: [] }, { data: [] }, { data: [] }, { data: [] }];
  const dimensionIds = (dimensions ?? []).map((dimension) => dimension.id);
  const { data: dimensionValues } = dimensionIds.length ? await supabase.from('accounting_dimension_values')
    .select('id, dimension_id, name').in('dimension_id', dimensionIds).eq('active', true).order('name') : { data: [] };
  const selectedDimension = dimensionValues?.find((value) => value.id === query.dimension);
  const reportPeriod = periods?.find((period) => period.id === query.period)
    ?? periods?.find((period) => period.status === 'open') ?? periods?.[0];
  const { data: canWrite } = selected ? await supabase.rpc('has_permission', {
    required_permission: 'accounting.write', target_company: selected.company_id, target_taxpayer: selected.taxpayer_id,
  }) : { data: false };
  const openPeriod = canWrite && reportPeriod?.status === 'open' ? reportPeriod : undefined;
  const [{ data: snapshots, error: snapshotsError }, { data: canApproveReopening }] = selected && reportPeriod ? await Promise.all([
    supabase.from('accounting_period_snapshots').select('id, closed_at, balance, debit_total, credit_total, entry_count')
      .eq('period_id', reportPeriod.id).order('closed_at', { ascending: false }).limit(20),
    canWrite && reportPeriod.status === 'closed' ? supabase.rpc('has_permission', {
      required_permission: 'identity.manage', target_company: selected.company_id, target_taxpayer: selected.taxpayer_id,
    }) : Promise.resolve({ data: false }),
  ]) : [{ data: [], error: null }, { data: false }];
  const [{ data: documents, error: documentError }, { data: bankCandidates, error: bankError }] = selected && reportPeriod ? await Promise.all([
    supabase.from('accounting_source_documents')
      .select('id, document_kind, document_type, series, number, issue_date, counterparty_name, taxable_base, tax_amount, total_amount, currency_code, exchange_rate, status, observation, journal_entry_id')
      .eq('taxpayer_id', selected.id).gte('issue_date', reportPeriod.starts_on).lte('issue_date', reportPeriod.ends_on)
      .order('issue_date', { ascending: false }).order('id').limit(50),
    selected.is_internal ? supabase.from('accounting_bank_candidates')
      .select('movement_id, journal_entry_id, statement_ref, statement_date, amount, reconciliation_id')
      .eq('taxpayer_id', selected.id).eq('period_id', reportPeriod.id)
      .order('statement_date', { ascending: false }).order('movement_id').limit(50)
      : Promise.resolve({ data: [], error: null }),
  ]) : [{ data: [], error: null }, { data: [], error: null }];
  const ledgerQuery = selected && reportPeriod ? supabase.from('accounting_general_ledger')
    .select('line_id, entry_date, account_code, account_name, memo, debit, credit, journal_entry_id, dimension_name, dimension_value_name')
    .eq('taxpayer_id', selected.id).eq('period_id', reportPeriod.id) : null;
  if (ledgerQuery && selectedDimension) ledgerQuery.eq('dimension_value_id', selectedDimension.id);
  const [{ data: entries, error: journalError }, { data: trialBalance, error: balanceError }, { data: ledger, error: ledgerError }, { data: statement, error: statementError }] = selected && reportPeriod && ledgerQuery ? await Promise.all([
    supabase.from('accounting_journal').select('id, entry_date, memo, status, source_type, source_id, total_debit, total_credit, line_count').eq('taxpayer_id', selected.id).eq('period_id', reportPeriod.id).order('entry_date', { ascending: false }).order('id').limit(50),
    supabase.from('accounting_trial_balance').select('account_id, code, name, debit, credit, balance').eq('taxpayer_id', selected.id).eq('period_id', reportPeriod.id).order('code').order('account_id'),
    ledgerQuery.order('account_code').order('entry_date').order('line_id').limit(50),
    supabase.from('accounting_financial_statement').select('account_type, statement_amount').eq('taxpayer_id', selected.id).eq('period_id', reportPeriod.id).order('account_type'),
  ]) : [{ data: [], error: null }, { data: [], error: null }, { data: [], error: null }, { data: [], error: null }];
  const entryIds = (entries ?? []).map((entry) => entry.id);
  const { data: lines, error: linesError } = entryIds.length ? await supabase.from('accounting_journal_lines')
    .select('id, journal_entry_id, description, debit, credit, accounting_accounts(code, name)').in('journal_entry_id', entryIds)
    .overrideTypes<JournalLine[], { merge: false }>()
    : { data: [], error: null };
  const chart = reportPeriod ? charts?.find((item) => item.valid_from <= reportPeriod.ends_on
    && (!item.valid_until || item.valid_until >= reportPeriod.ends_on)) : charts?.[0];
  const { data: accounts } = chart ? await supabase.from('accounting_accounts').select('id, code, name, account_type')
    .eq('chart_version_id', chart.id).eq('active', true).eq('allows_posting', true).order('code') : { data: [] };
  const { data: financeAllowed } = await supabase.rpc('has_permission', {
    required_permission: 'finance.read', target_company: selected?.company_id ?? null,
  });
  const { data: operations } = selected?.is_internal && financeAllowed ? await supabase.from('finance_operations')
    .select('id, operation_type, amount, occurred_at, category_id').eq('company_id', selected.company_id)
    .in('operation_type', ['income', 'expense']).order('occurred_at', { ascending: false }).limit(25) : { data: [] };
  const entriesBySource = new Set((entries ?? []).filter((entry) => entry.source_type === 'finance_operation').map((entry) => entry.source_id));
  const pendingOperations = (operations ?? []).filter((operation) => !entriesBySource.has(operation.id));
  const notice = typeof query.error === 'string' ? query.error : undefined;

  return <section className="dashboard">
    <p className="eyebrow">CONTABILIDAD GENERAL</p><h1>Contabilidad</h1>
    <p className="description">Asientos, comprobantes, activos y saldos por contribuyente. Cada reporte proviene de asientos contabilizados.</p>
    <p className="mt-3"><Link href={selected ? `/contabilidad/configuracion?taxpayer=${selected.id}` : '/contabilidad/configuracion'}>Abrir configuración contable</Link></p>
    <p className="mt-3"><Link href={selected ? `/contabilidad/tributario?taxpayer=${selected.id}` : '/contabilidad/tributario'}>Libros e impuestos</Link></p>
    {query.contabilizado && <p className="notice" role="status">Asiento contabilizado.</p>}
    {query.borrador && <p className="notice" role="status">Asiento guardado como borrador para revisión.</p>}
    {query.registrado && <p className="notice" role="status">Operación contabilizada.</p>}
    {query.documento && <p className="notice" role="status">Comprobante recibido y pendiente de revisión.</p>}
    {query.revisado && <p className="notice" role="status">Revisión del comprobante registrada.</p>}
    {query.conciliado && <p className="notice" role="status">Conciliación bancaria registrada.</p>}
    {query.reversado && <p className="notice" role="status">Reverso contabilizado.</p>}
    {query.cerrado && <p className="notice" role="status">Periodo cerrado.</p>}
    {query.reabierto && <p className="notice" role="status">Periodo reabierto. El balance del cierre anterior se conservó.</p>}
    {notice && <p className="error" role="alert">{notice === 'duplicado' ? 'El comprobante ya existe para este RUC.' : 'No se pudo completar la acción. Revisa permisos, periodo y datos contables.'}</p>}
    {taxpayerError && <p className="error" role="alert">No se pudieron cargar los contribuyentes autorizados.</p>}
    <section className="crm-panel accounting-scope">
      <form method="get" className="accounting-filter"><label htmlFor="accounting-taxpayer">Contribuyente / RUC</label>
        <select id="accounting-taxpayer" name="taxpayer" defaultValue={selected?.id ?? ''}>
          {(taxpayers ?? []).map((item) => <option key={item.id} value={item.id}>{item.legal_name} · {item.taxpayer_id}</option>)}
        </select><button type="submit">Abrir RUC</button>
      </form>
      {!selected && <p className="empty-state">No tienes RUC contables asignados.</p>}
      {selected && <p className="accounting-meta">PCGE: {chart?.version ?? 'Sin versión activa'}</p>}
      {selected && !!periods?.length && <form method="get" className="accounting-filter mt-4">
        <input type="hidden" name="taxpayer" value={selected.id}/>
        <label htmlFor="report-period">Periodo contable</label>
        <select id="report-period" name="period" defaultValue={reportPeriod?.id}>{periods.map((period) => <option key={period.id} value={period.id}>{period.starts_on} a {period.ends_on} · {period.status === 'open' ? 'Abierto' : 'Cerrado'}</option>)}</select>
        <button type="submit">Consultar periodo</button>
      </form>}
    </section>
    {selected && <>
      <div className="accounting-grid">
        <section className="crm-panel"><h2>Diario contable</h2>
          {journalError ? <p role="alert">No se pudo consultar el diario.</p> : !entries?.length ? <p className="empty-state">No hay asientos en el periodo.</p> : <div className="crm-list">{entries.map((entry) => <article className="accounting-entry" key={entry.id} id={`asiento-${entry.id}`}>
            <div><strong>{entry.entry_date} · {entry.memo}</strong><p>{entry.source_type} · {entry.line_count} líneas · Debe {entry.total_debit} / Haber {entry.total_credit}</p></div>
            <span className={`status-tag ${entry.status === 'posted' ? 'accounting-posted' : ''}`}>{entry.status === 'posted' ? 'Contabilizado' : 'Borrador'}</span>
            <details className="w-full"><summary>Ver líneas del asiento</summary>{linesError ? <p role="alert">No se pudieron consultar las líneas.</p> : <ul>{lines?.filter((line) => line.journal_entry_id === entry.id).map((line) => <li key={line.id}>{line.accounting_accounts?.code} {line.accounting_accounts?.name} · {line.description} · Debe {line.debit} / Haber {line.credit}</li>)}</ul>}</details>
            {entry.status === 'draft' && openPeriod && !linesError && lines?.filter((line) => line.journal_entry_id === entry.id).length === entry.line_count && <form action={postAccountingDraft}><input type="hidden" name="entry_id" value={entry.id}/><button className="secondary" type="submit">Contabilizar borrador</button></form>}
            {entry.status === 'posted' && entry.source_type !== 'reversal' && canWrite && periods?.some((p) => p.status === 'open' && p.ends_on >= entry.entry_date) && <details className="w-full">
              <summary>{entry.source_type === 'fixed_asset_depreciation' ? 'Revertir depreciaci?n' : 'Revertir asiento'}</summary>
              <form action={reverseAccountingEntry} className="auth-form">
                <input type="hidden" name="entry_id" value={entry.id}/><input type="hidden" name="taxpayer_id" value={selected.id}/>
                <input type="hidden" name="idempotency_key" value={randomUUID()}/>
                <label>Periodo de destino<select name="period_id" required>
                  {periods.filter((p) => p.status === 'open' && p.ends_on >= entry.entry_date).map((p) =>
                    <option key={p.id} value={p.id}>{p.starts_on} a {p.ends_on}</option>)}
                </select></label>
                <label>Fecha del reverso<input name="entry_date" type="date" min={entry.entry_date} required/></label>
                <label>Motivo del reverso<input name="reason" minLength={3} maxLength={231} required/></label>
                <button type="submit">Contabilizar reverso</button>
              </form>
            </details>}
          </article>)}</div>}
        </section>
        <section className="crm-panel"><h2>Balance de comprobación</h2>
          {balanceError ? <p role="alert">No se pudo consultar el balance.</p> : !trialBalance?.length ? <p className="empty-state">Sin asientos contabilizados en el periodo.</p> : <div className="accounting-table-wrap"><table className="accounting-table"><thead><tr><th>Cuenta</th><th>Debe</th><th>Haber</th><th>Saldo</th></tr></thead><tbody>{trialBalance.map((row) => <tr key={row.account_id}><th scope="row">{row.code} · {row.name}</th><td>{row.debit}</td><td>{row.credit}</td><td>{row.balance}</td></tr>)}</tbody></table></div>}
        </section>
      </div>
      <section className="crm-panel accounting-section"><h2>Libro mayor</h2>
        {reportPeriod && !!dimensionValues?.length && <form method="get" className="accounting-filter mb-4">
          <input type="hidden" name="taxpayer" value={selected.id}/><input type="hidden" name="period" value={reportPeriod.id}/>
          <label htmlFor="ledger-dimension">Dimensión del mayor</label>
          <select id="ledger-dimension" name="dimension" defaultValue={selectedDimension?.id ?? ''}>
            <option value="">Todas</option>
            {dimensionValues.map((value) => <option key={value.id} value={value.id}>{dimensions?.find((item) => item.id === value.dimension_id)?.name} · {value.name}</option>)}
          </select><button>Filtrar mayor</button>
        </form>}
        {ledgerError ? <p role="alert">No se pudo consultar el mayor.</p> : !ledger?.length ? <p className="empty-state">Sin movimientos contabilizados en el periodo.</p> : <><p>Hasta 50 líneas, ordenadas por cuenta y fecha.</p><div className="accounting-table-wrap"><table className="accounting-table"><thead><tr><th>Cuenta</th><th>Fecha</th><th>Concepto</th><th>Debe</th><th>Haber</th></tr></thead><tbody>{ledger.map((row) => <tr key={row.line_id}><th scope="row">{row.account_code} · {row.account_name}</th><td>{row.entry_date}</td><td>{row.memo}{row.dimension_value_name && <><br/>{row.dimension_name} ? {row.dimension_value_name}</>}</td><td>{row.debit}</td><td>{row.credit}</td></tr>)}</tbody></table></div></>}
      </section>
      <section className="crm-panel accounting-section"><h2>Saldos por tipo de cuenta</h2>
        {statementError ? <p role="alert">No se pudieron consultar los saldos.</p> : !statement?.length ? <p className="empty-state">Sin saldos contabilizados en el periodo.</p> : <dl>{statement.map((row) => <div className="campaign-row" key={row.account_type}><dt>{({ asset: 'Activos', liability: 'Pasivos', equity: 'Patrimonio', income: 'Ingresos', expense: 'Gastos' } as Record<string, string>)[row.account_type]}</dt><dd>{row.statement_amount}</dd></div>)}</dl>}
      </section>
      {openPeriod && accounts?.length ? <div className="accounting-grid">
        <section className="crm-panel"><h2>Preparar ajuste</h2><p>El asiento queda en borrador hasta revisión y contabilización.</p>
          <form action={prepareManualAdjustment} className="auth-form accounting-form">
            <input type="hidden" name="taxpayer_id" value={selected.id}/><input type="hidden" name="period_id" value={openPeriod.id}/><input type="hidden" name="idempotency_key" value={randomUUID()}/>
            <label htmlFor="adjustment-date">Fecha</label><input id="adjustment-date" name="entry_date" type="date" min={openPeriod.starts_on} max={openPeriod.ends_on} defaultValue={openPeriod.ends_on} required/>
            <label htmlFor="adjustment-memo">Concepto</label><input id="adjustment-memo" name="memo" minLength={2} maxLength={240} required/>
            <label htmlFor="adjustment-debit">Cuenta deudora</label><select id="adjustment-debit" name="debit_account_id" required>{accounts.map((account) => <option key={account.id} value={account.id}>{account.code} · {account.name}</option>)}</select>
            <label htmlFor="adjustment-credit">Cuenta acreedora</label><select id="adjustment-credit" name="credit_account_id" required>{accounts.map((account) => <option key={account.id} value={account.id}>{account.code} · {account.name}</option>)}</select>
            {!!dimensionValues?.length && <><label htmlFor="adjustment-dimension">Dimensión del ajuste (opcional)</label>
              <select id="adjustment-dimension" name="dimension"><option value="">Sin dimensión</option>
                {dimensionValues.map((value) => <option key={value.id} value={value.id}>{dimensions?.find((item) => item.id === value.dimension_id)?.name} · {value.name}</option>)}
              </select></>}
            <label htmlFor="adjustment-amount">Importe PEN</label><input id="adjustment-amount" name="amount" type="number" min="0.01" step="0.01" required/><button type="submit">Guardar borrador</button>
          </form>
        </section>
        <section className="crm-panel"><h2>Registrar comprobante</h2>
          <form action={registerAccountingDocument} className="auth-form accounting-form">
            <input type="hidden" name="id" value={randomUUID()}/><input type="hidden" name="taxpayer_id" value={selected.id}/>
            <input type="hidden" name="period_id" value={openPeriod.id}/>
            <label htmlFor="document-kind">Registro</label><select id="document-kind" name="kind"><option value="purchase">Compra</option><option value="sale">Venta</option></select>
            <label htmlFor="document-type">Tipo de comprobante</label><input id="document-type" name="document_type" maxLength={40} required/>
            <label htmlFor="document-series">Serie</label><input id="document-series" name="series" maxLength={30} required/>
            <label htmlFor="document-number">Número</label><input id="document-number" name="number" maxLength={40} required/>
            <label htmlFor="document-date">Emisión</label><input id="document-date" name="issue_date" type="date" min={openPeriod.starts_on} max={openPeriod.ends_on} required/>
            <label htmlFor="document-counterparty">Proveedor o cliente</label><input id="document-counterparty" name="counterparty" maxLength={180} required/>
            <label htmlFor="document-taxid">ID de contraparte (obligatorio en compras)</label><input id="document-taxid" name="counterparty_tax_id" inputMode="numeric" pattern="[0-9]{8,15}" maxLength={15}/>
            <label htmlFor="document-currency">Moneda del comprobante</label><select id="document-currency" name="currency">
              <option value="PEN">PEN</option><option value="USD">USD</option><option value="EUR">EUR</option>
            </select>
            <label htmlFor="document-rate">Tipo de cambio a PEN (1 para soles)</label><input id="document-rate" name="exchange_rate" type="number" min="0.00000001" step="0.00000001" defaultValue="1" required/>
            <label htmlFor="document-amount">Total en moneda del comprobante</label><input id="document-amount" name="amount" type="number" min="0.01" step="0.01" required/>
            <label htmlFor="document-tax">Tributo incluido en el total</label><input id="document-tax" name="tax" type="number" min="0" step="0.01" defaultValue="0" required/>
            <label htmlFor="document-payment">Condición de pago</label><select id="document-payment" name="payment_condition">
              <option value="unclassified">Por confirmar</option><option value="cash">Contado</option><option value="credit">Crédito</option>
            </select><button type="submit">Recibir comprobante</button>
          </form>
        </section>
      </div> : null}
      {openPeriod && accounts?.length ? <section className="crm-panel accounting-section"><h2>Preparar provisión</h2><p>La provisión queda en borrador hasta revisión; las cuentas deben estar habilitadas en el PCGE activo.</p>
        <form action={prepareAccountingProvision} className="auth-form accounting-form"><input type="hidden" name="id" value={randomUUID()}/><input type="hidden" name="taxpayer_id" value={selected.id}/><input type="hidden" name="period_id" value={openPeriod.id}/><input type="hidden" name="idempotency_key" value={randomUUID()}/>
          <label htmlFor="provision-date">Fecha de asiento</label><input id="provision-date" name="entry_date" type="date" min={openPeriod.starts_on} max={openPeriod.ends_on} defaultValue={openPeriod.ends_on} required/>
          <label htmlFor="provision-description">Concepto</label><input id="provision-description" name="description" minLength={2} maxLength={180} required/>
          <label htmlFor="provision-due">Vencimiento (opcional)</label><input id="provision-due" name="due_date" type="date"/>
          <label htmlFor="provision-expense">Cuenta de gasto</label><select id="provision-expense" name="expense_account_id" required>{accounts.filter((account) => account.account_type === 'expense').map((account) => <option key={account.id} value={account.id}>{account.code} · {account.name}</option>)}</select>
          <label htmlFor="provision-liability">Cuenta de pasivo</label><select id="provision-liability" name="liability_account_id" required>{accounts.filter((account) => account.account_type === 'liability').map((account) => <option key={account.id} value={account.id}>{account.code} · {account.name}</option>)}</select>
          <label htmlFor="provision-amount">Importe PEN</label><input id="provision-amount" name="amount" type="number" min="0.01" step="0.01" required/><button type="submit">Preparar borrador</button>
        </form>
      </section> : null}
      {openPeriod && <section className="crm-panel accounting-section"><h2>Cerrar periodo</h2><p>El cierre se rechaza si quedan borradores pendientes.</p><form action={closeAccountingPeriod} className="accounting-filter"><input type="hidden" name="taxpayer_id" value={selected.id}/><input type="hidden" name="period_id" value={openPeriod.id}/><label htmlFor="accounting-close-reason">Motivo del cierre</label><input id="accounting-close-reason" name="reason" minLength={3} maxLength={240} required/><button type="submit">Cerrar periodo</button></form></section>}
      {reportPeriod && <section className="crm-panel accounting-section">
        <h2>Historial de cierres</h2>
        {snapshotsError ? <p role="alert">No se pudieron consultar los cierres.</p> : !snapshots?.length
          ? <p className="empty-state">No hay balances de cierre guardados.</p>
          : snapshots.map((snapshot) => <details key={snapshot.id} className="mb-3">
            <summary>{new Intl.DateTimeFormat('es-PE',{dateStyle:'medium',timeStyle:'short',timeZone:'America/Lima'}).format(new Date(snapshot.closed_at))} · {snapshot.entry_count} asientos · Debe {snapshot.debit_total} / Haber {snapshot.credit_total}</summary>
            <div className="accounting-table-wrap"><table className="accounting-table"><thead><tr><th>Cuenta</th><th>Debe</th><th>Haber</th><th>Saldo</th></tr></thead><tbody>
              {(snapshot.balance as {code:string;name:string;debit:string;credit:string;balance:string}[]).map((row, index) =>
                <tr key={index}><th scope="row">{row.code} · {row.name}</th><td>{row.debit}</td><td>{row.credit}</td><td>{row.balance}</td></tr>)}
            </tbody></table></div>
          </details>)}
        {canApproveReopening && <form action={reopenAccountingPeriod} className="auth-form accounting-form">
          <input type="hidden" name="taxpayer_id" value={selected.id}/><input type="hidden" name="period_id" value={reportPeriod.id}/>
          <label>Motivo de la reapertura<input name="reason" minLength={3} maxLength={240} required/></label>
          <button type="submit">Reabrir periodo</button>
        </form>}
      </section>}
      {selected.is_internal && <section className="crm-panel accounting-section"><h2>Operaciones de tesorería por contabilizar</h2>
        {!financeAllowed ? <p className="empty-state">Tu perfil no tiene lectura de tesorería.</p> : !pendingOperations.length ? <p className="empty-state">No hay operaciones pendientes de contabilización.</p> : <div className="crm-list">{pendingOperations.map((operation) => {
          const date = operation.occurred_at.slice(0, 10);
          const period = openPeriod && date >= openPeriod.starts_on && date <= openPeriod.ends_on ? openPeriod : undefined;
          return <article className="accounting-entry" key={operation.id}><div><strong>{operation.operation_type === 'income' ? 'Ingreso' : 'Gasto'} · {operation.amount}</strong><p>{operation.occurred_at.slice(0, 10)}</p></div>
            {period && <form action={postFinanceOperation}><input type="hidden" name="taxpayer_id" value={selected.id}/><input type="hidden" name="operation_id" value={operation.id}/><input type="hidden" name="period_id" value={period.id}/><input type="hidden" name="idempotency_key" value={randomUUID()}/><button type="submit">Crear asiento</button></form>}
          </article>;
        })}</div>}
      </section>}
      {reportPeriod && <DocumentReview documents={documents ?? []} scope={{ taxpayer: selected.id, period: reportPeriod.id }}
        accounts={accounts ?? []} canReview={Boolean(openPeriod)} open={Boolean(openPeriod && accounts?.length)} error={Boolean(documentError)}/>}
      {reportPeriod && selected.is_internal && financeAllowed && <BankReconciliation candidates={bankCandidates ?? []}
        scope={{ taxpayer: selected.id, period: reportPeriod.id }} canWrite={Boolean(canWrite)} error={Boolean(bankError)}/>}
      <div className="accounting-grid accounting-section">
        <section className="crm-panel"><h2>Activos y depreciación</h2>{!assets?.length ? <p className="empty-state">No hay activos registrados.</p> : <div className="crm-list">{assets.map((asset) => <article className="accounting-entry" key={asset.id}><div><strong>{asset.name}</strong><p>Costo {asset.cost} · Acumulada {asset.accumulated_depreciation} · Vida útil {asset.useful_life_months} meses</p></div>
          {openPeriod && <form action={prepareAssetDepreciation}><input type="hidden" name="taxpayer_id" value={selected.id}/><input type="hidden" name="asset_id" value={asset.id}/><input type="hidden" name="period_id" value={openPeriod.id}/><input type="hidden" name="idempotency_key" value={randomUUID()}/><button className="secondary" type="submit">Preparar borrador</button></form>}
        </article>)}</div>}</section>
      </div>
    </>}
  </section>;
}
