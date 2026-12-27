import { randomUUID } from 'node:crypto';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { assignObligationPayment, createObligation } from '@/modules/finance/actions';

export default async function ObligationsPage({ searchParams }: {
  searchParams: Promise<{ error?: string; registrado?: string }>;
}) {
  const query = await searchParams;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { data: allowed } = await supabase.rpc('has_permission', { required_permission: 'finance.read' });
  if (!allowed) redirect('/inicio');
  const [companies, obligations, operations] = await Promise.all([
    supabase.from('companies').select('id, name').order('name'),
    supabase.from('finance_obligation_balances').select('*').order('due_date').order('id').limit(50),
    supabase.from('finance_operations').select('id, company_id, operation_type, amount, external_reference').in('operation_type', ['income', 'expense']).order('occurred_at', { ascending: false }).limit(100),
  ]);
  return <section className="dashboard">
    <Link href="/finanzas">Volver a Finanzas</Link>
    <h1>Cuentas por cobrar y pagar</h1>
    {query.error && <p role="alert">No se pudo guardar. Revisa los permisos, el monto y el saldo disponible.</p>}
    {query.registrado && <p role="status">Operación registrada.</p>}
    {(companies.error || obligations.error || operations.error) && <p role="alert">No se pudo cargar toda la información.</p>}
    <form className="auth-form" action={createObligation}>
      <input type="hidden" name="id" value={randomUUID()} />
      <label>Empresa <select name="company_id" required>{companies.data?.map((company) => <option key={company.id} value={company.id}>{company.name}</option>)}</select></label>
      <label>Tipo <select name="type"><option value="receivable">Por cobrar</option><option value="payable">Por pagar</option></select></label>
      <label>Descripción <input name="description" required minLength={2} maxLength={180} /></label>
      <label>Contraparte <input name="counterparty" required minLength={2} maxLength={180} /></label>
      <label>Monto <input name="amount" required type="number" min="0.01" step="0.01" /></label>
      <label>Vencimiento <input name="due_date" type="date" /></label>
      <button type="submit">Registrar obligación</button>
    </form>
    <h2>Obligaciones</h2>
    {obligations.data?.map((item) => {
      const type = item.obligation_type === 'receivable' ? 'income' : 'expense';
      const candidates = operations.data?.filter((operation) => operation.company_id === item.company_id && operation.operation_type === type);
      return <article key={item.id} className="crm-panel">
        <h3>{item.description}</h3>
        <p>{item.counterparty} · {type === 'income' ? 'Por cobrar' : 'Por pagar'}</p>
        <p>Total {item.total_amount} · Pendiente {item.pending_amount}{item.due_date ? ` · Vence el ${item.due_date}` : ''}</p>
        {item.pending_amount !== '0.00' && !!candidates?.length && <form className="auth-form" action={assignObligationPayment}>
          <input type="hidden" name="obligation_id" value={item.id} />
          <label>Movimiento <select name="operation_id" required>{candidates.map((operation) => <option key={operation.id} value={operation.id}>{operation.external_reference || operation.id} · {operation.amount}</option>)}</select></label>
          <label>Monto por aplicar <input name="amount" required type="number" min="0.01" step="0.01" /></label>
          <button type="submit">Aplicar movimiento</button>
        </form>}
      </article>;
    })}
  </section>;
}
