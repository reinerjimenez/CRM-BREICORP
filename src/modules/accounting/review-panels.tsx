import { randomUUID } from 'node:crypto';
import { prepareAccountingDocumentEntry, reviewAccountingDocument, reconcileBankEntry } from './actions';

type Scope = { taxpayer: string; period: string };
type AccountOption = { id: string; code: string; name: string };
type Document = {
  id: string;
  document_kind: string;
  document_type: string;
  series: string;
  number: string;
  issue_date: string;
  counterparty_name: string;
  taxable_base: number;
  tax_amount: number;
  total_amount: number;
  currency_code: string;
  exchange_rate: number;
  status: string;
  observation: string | null;
  journal_entry_id: string | null;
};
type BankCandidate = {
  movement_id: string;
  journal_entry_id: string;
  statement_ref: string;
  statement_date: string;
  amount: string;
  reconciliation_id: string | null;
};

function ScopeFields({ taxpayer, period }: Scope) {
  return <>
    <input type="hidden" name="taxpayer_id" value={taxpayer}/>
    <input type="hidden" name="period_id" value={period}/>
  </>;
}

function AccountSelect({ name, label, accounts }: { name: string; label: string; accounts: AccountOption[] }) {
  return <label>{label}<select name={name} required defaultValue="">
    <option value="" disabled>Selecciona una cuenta</option>
    {accounts.map((account) => <option key={account.id} value={account.id}>{account.code} · {account.name}</option>)}
  </select></label>;
}

const documentStatuses: Record<string, string> = {
  received: 'Recibido', in_review: 'En revisión', observed: 'Observado', accepted: 'Aceptado',
};

export function DocumentReview({ documents, scope, accounts, canReview, open, error }: {
  documents: Document[]; scope: Scope; accounts: AccountOption[]; canReview: boolean; open: boolean; error: boolean;
}) {
  return <section className="crm-panel accounting-section" id="comprobantes">
    <h2>Comprobantes del periodo</h2>
    {error ? <p role="alert">No se pudieron consultar los comprobantes.</p> : !documents.length
      ? <p className="empty-state">No hay comprobantes registrados en este periodo.</p>
      : <div className="crm-list">{documents.map((document) => {
        const purchase = document.document_kind === 'purchase';
        const scopeFields = <><ScopeFields {...scope}/><input type="hidden" name="document_id" value={document.id}/></>;
        return <article key={document.id} className="accounting-entry">
          <div><strong>{purchase ? 'Compra' : document.document_kind === 'sale' ? 'Venta' : document.document_kind} · {document.document_type} {document.series}-{document.number}</strong>
            <p>{document.counterparty_name} · {document.issue_date}</p>
            <p>Base {document.currency_code} {document.taxable_base} · Tributo {document.currency_code} {document.tax_amount}</p>
            <p>Total contable PEN {document.total_amount}{document.currency_code !== 'PEN' && ` · Tipo de cambio ${document.exchange_rate}`}</p>
            {document.observation && <p>Observación: {document.observation}</p>}
          </div>
          <span className="status-tag">{documentStatuses[document.status] ?? document.status}</span>
          {document.journal_entry_id && <a href={'#asiento-' + document.journal_entry_id}>Ver asiento en el diario</a>}
          {canReview && !document.journal_entry_id && <>
            {(document.status === 'received' || document.status === 'observed') && <form action={reviewAccountingDocument}>
              {scopeFields}<button name="status" value="in_review">Poner en revisión</button>
            </form>}
            {document.status === 'in_review' && <div className="w-full">
              <form action={reviewAccountingDocument}>{scopeFields}<button name="status" value="accepted">Aceptar comprobante</button></form>
              <form action={reviewAccountingDocument} className="auth-form">{scopeFields}
                <label>Motivo de observación<input name="reason" minLength={3} maxLength={240} required/></label>
                <button name="status" value="observed">Registrar observación</button>
              </form>
            </div>}
            {open && document.status === 'accepted' && (purchase || document.document_kind === 'sale') && <details className="w-full">
              <summary>Preparar asiento del comprobante</summary>
              <form action={prepareAccountingDocumentEntry} className="auth-form">{scopeFields}
                <input type="hidden" name="key" value={randomUUID()}/>
                <AccountSelect label={purchase ? 'Cuenta de gasto o activo' : 'Cuenta de ingreso'} name="base_account" accounts={accounts}/>
                <AccountSelect label={purchase ? 'Cuenta por pagar o caja' : 'Cuenta por cobrar o caja'} name="counterpart_account" accounts={accounts}/>
                {document.tax_amount > 0 && <AccountSelect label="Cuenta del tributo declarado" name="tax_account" accounts={accounts}/>}
                <button>Preparar borrador</button>
              </form>
            </details>}
          </>}
        </article>;
      })}</div>}
  </section>;
}

export function BankReconciliation({ candidates, scope, canWrite, error }: {
  candidates: BankCandidate[]; scope: Scope; canWrite: boolean; error: boolean;
}) {
  return <section className="crm-panel accounting-section" id="conciliacion">
    <h2>Conciliación bancaria contable</h2>
    <p>Partidas del extracto verificadas en Tesorería que ya tienen asiento contabilizado.</p>
    {error ? <p role="alert">No se pudieron consultar las partidas.</p> : !candidates.length
      ? <p className="empty-state">No hay partidas con extracto y asiento para este periodo.</p>
      : <div className="crm-list">{candidates.map((item) => <article className="accounting-entry" key={item.movement_id}>
        <div><strong>{item.statement_ref}</strong><p>{item.statement_date} · Importe {item.amount}</p>
          <a href={'#asiento-' + item.journal_entry_id}>Ver asiento en el diario</a></div>
        {item.reconciliation_id ? <span className="status-tag accounting-posted">Conciliado</span>
          : canWrite && <form action={reconcileBankEntry}>
            <ScopeFields {...scope}/>
            <input type="hidden" name="movement_id" value={item.movement_id}/>
            <input type="hidden" name="entry_id" value={item.journal_entry_id}/>
            <button>Confirmar conciliación</button>
          </form>}
      </article>)}</div>}
  </section>;
}
