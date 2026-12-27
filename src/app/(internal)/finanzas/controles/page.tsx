import { randomUUID } from 'node:crypto';
import Decimal from 'decimal.js';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { issueAdvance, matchTreasuryStatement, requestTreasuryAccount, saveTreasuryControl } from '@/modules/finance/actions';

const funds: Record<string, string> = { own: 'Propios', third_party: 'De terceros', advance: 'Anticipos' };
const controls: Record<string, string> = { opening: 'Saldo inicial aprobado', reversal: 'Reverso', reconciliation: 'Conciliación' };

export default async function TreasuryControls({ searchParams }: {
  searchParams: Promise<{ error?: string; registrado?: string }>;
}) {
  const query = await searchParams;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const [companies, accounts, operations, history, movements, matches, advances, categories] = await Promise.all([
    supabase.from('companies').select('id, name').order('name'),
    supabase.from('finance_accounts').select('id, name, fund_kind, account_type, opening_status, currency_code').eq('active', true).order('name'),
    supabase.from('finance_operations').select('id, account_id, amount, external_reference').order('occurred_at', { ascending: false }).limit(50),
    supabase.from('finance_controls').select('id, kind, reference, amount, ledger_balance, operation_id').order('created_at', { ascending: false }).limit(50),
    supabase.from('financial_movements').select('id, account_id, amount_signed').order('created_at', { ascending: false }).limit(100),
    supabase.from('finance_statement_matches').select('movement_id, statement_ref, statement_date').order('created_at', { ascending: false }).limit(100),
    supabase.from('finance_advance_balances').select('*').order('id').limit(50),
    supabase.from('finance_categories').select('id,company_id,name').eq('flow_type','expense').eq('active',true).order('name'),
  ]);
  return <section className="dashboard">
    <Link href="/finanzas">Volver a Finanzas</Link>
    <h1>Controles de tesorería</h1>
    {query.error && <p role="alert">No se pudo guardar. Revisa los permisos, el saldo y el estado del movimiento.</p>}
    {query.registrado && <p role="status">Control guardado.</p>}
    {[companies, accounts, operations, history, movements, matches, advances, categories].some((result) => result.error) && <p role="alert">Parte de la información no está disponible.</p>}
    <section className="crm-panel">
      <h2>Nueva cuenta</h2>
      <form className="auth-form" action={requestTreasuryAccount}>
        <input type="hidden" name="id" value={randomUUID()} />
        <label>Empresa <select name="company" required>{companies.data?.map((company) => <option key={company.id} value={company.id}>{company.name}</option>)}</select></label>
        <label>Nombre <input name="name" required maxLength={120} /></label>
        <label>Tipo <select name="type"><option value="bank">Banco</option><option value="cash">Caja</option></select></label>
        <label>Fondos <select name="fund">{Object.entries(funds).map(([key, label]) => <option key={key} value={key}>{label}</option>)}</select></label>
        <button>Crear cuenta pendiente de aprobación</button>
      </form>
    </section>
    {accounts.data?.map((account) => {
      const opening = account.opening_status === 'pending';
      return <section key={account.id} className="crm-panel">
        <h2>{account.name} · {funds[account.fund_kind]}</h2>
        {(opening || account.account_type === 'bank') && <form className="auth-form" action={saveTreasuryControl}>
          <input type="hidden" name="id" value={randomUUID()} />
          <input type="hidden" name="account" value={account.id} />
          <input type="hidden" name="kind" value={opening ? 'opening' : 'reconciliation'} />
          <label>{opening ? 'Saldo inicial' : 'Saldo del extracto'} ({account.currency_code}) <input name="amount" type="number" min="0" step="0.01" required /></label>
          <label>Referencia del respaldo <input name="reference" required minLength={2} maxLength={180} /></label>
          <button>{opening ? 'Aprobar saldo inicial' : 'Registrar conciliación'}</button>
        </form>}
        {operations.data?.filter((operation) => operation.account_id === account.id && !history.data?.some((entry) => entry.operation_id === operation.id)).map((operation) =>
          <form key={operation.id} className="auth-form" action={saveTreasuryControl}>
            <input type="hidden" name="id" value={randomUUID()} />
            <input type="hidden" name="account" value={account.id} />
            <input type="hidden" name="kind" value="reversal" />
            <input type="hidden" name="operation" value={operation.id} />
            <label>Motivo del reverso de {operation.external_reference || operation.id} ({operation.amount}) <input name="reference" required minLength={2} maxLength={180} /></label>
            <button>Registrar reverso</button>
          </form>)}
      </section>;
    })}
    <section className="crm-panel">
      <h2>Conciliar un movimiento bancario</h2>
      <form className="auth-form" action={matchTreasuryStatement}>
        <input type="hidden" name="id" value={randomUUID()} />
        <label>Movimiento <select name="movement" required>
          {movements.data?.map((movement) => {
            const account = accounts.data?.find((item) => item.id === movement.account_id && item.account_type === 'bank');
            if (!account || matches.data?.some((match) => match.movement_id === movement.id)) return null;
            return <option key={movement.id} value={movement.id}>{account.name} · {movement.amount_signed} · {movement.id}</option>;
          })}
        </select></label>
        <label>Referencia de la partida <input name="reference" required minLength={2} maxLength={180} /></label>
        <label>Fecha del extracto <input name="date" type="date" required /></label>
        <label>Importe del extracto (negativo para salidas) <input name="amount" type="number" step="0.01" required /></label>
        <button>Conciliar partida</button>
      </form>
      <ul>{matches.data?.map((match) => <li key={match.movement_id}>{match.statement_date} · {match.statement_ref}</li>)}</ul>
    </section>
    <section className="crm-panel">
      <h2>Registrar anticipo recuperable</h2>
      <form action={issueAdvance} className="auth-form">
        <input type="hidden" name="id" value={randomUUID()} />
        <input type="hidden" name="key" value={randomUUID()} />
        <label>Empresa <select name="company" required>{companies.data?.map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}</select></label>
        <label>Cuenta de anticipos <select name="account" required>{accounts.data?.filter((item) => item.fund_kind === 'advance' && item.opening_status !== 'pending').map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}</select></label>
        <label>Categoría <select name="category" required>{categories.data?.map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}</select></label>
        <label>Contraparte <input name="counterparty" required minLength={2} maxLength={180} /></label>
        <label>Referencia <input name="reference" required minLength={2} maxLength={120} /></label>
        <label>Monto <input name="amount" required type="number" min="0.01" step="0.01" /></label>
        <label>Fecha de recuperación <input name="due_date" type="date" /></label>
        <button>Registrar desembolso y cuenta por cobrar</button>
      </form>
      <h3>Anticipos pendientes</h3>
      <ul>{advances.data?.map((advance) => <li key={advance.id}>{advance.status} · desembolsado {advance.amount} · pendiente {advance.pending_amount}</li>)}</ul>
    </section>
    <h2>Historial de controles</h2>
    <ul>{history.data?.map((entry) => <li key={entry.id}>
      {controls[entry.kind]} · {entry.reference}
      {entry.ledger_balance !== null && entry.amount !== null && ` · Diferencia ${new Decimal(entry.amount).minus(entry.ledger_balance).toFixed(2)}`}
    </li>)}</ul>
  </section>;
}
