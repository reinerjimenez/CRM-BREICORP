import { beforeEach, describe, expect, it, vi } from 'vitest';

const auth = vi.hoisted(() => ({ getUser: vi.fn() }));
const rpc = vi.hoisted(() => vi.fn());
vi.mock('@/lib/supabase/server', () => ({ createClient: vi.fn(async () => ({ auth, rpc })) }));
vi.mock('next/navigation', () => ({ redirect: (path: string) => { throw new Error(`REDIRECT:${path}`); } }));
import { closeAccountingPeriod, postAccountingDraft, postFinanceOperation, prepareAccountingDocumentEntry, prepareAccountingProvision, prepareAssetDepreciation, prepareManualAdjustment, registerAccountingDocument, reverseAccountingEntry, reviewAccountingDocument } from '@/modules/accounting/actions';

const taxpayerId = '11111111-1111-4111-8111-111111111111';
const recordId = '22222222-2222-4222-8222-222222222222';
const periodId = '33333333-3333-4333-8333-333333333333';
const idempotencyKey = '44444444-4444-4444-8444-444444444444';

describe('contabilidad multi-RUC', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    auth.getUser.mockResolvedValue({ data: { user: { id: 'accounting-user' } } });
  });

  it('revisa el comprobante y pide un borrador sin enviar importes editables', async () => {
    rpc.mockResolvedValue({ error: null });
    const form = new FormData();
    form.set('taxpayer_id', taxpayerId);
    form.set('period_id', periodId);
    form.set('document_id', recordId);
    form.set('status', 'observed');
    form.set('reason', 'Contrastar con el original');
    await expect(reviewAccountingDocument(form)).rejects.toThrow(
      `REDIRECT:/contabilidad?taxpayer=${taxpayerId}&period=${periodId}&revisado=1`,
    );
    expect(rpc).toHaveBeenLastCalledWith('review_accounting_document', {
      p_document: recordId, p_status: 'observed', p_reason: 'Contrastar con el original',
    });

    const baseAccount = '55555555-5555-4555-8555-555555555555';
    const counterpart = '66666666-6666-4666-8666-666666666666';
    form.set('base_account', baseAccount);
    form.set('counterpart_account', counterpart);
    form.set('key', idempotencyKey);
    form.set('amount', '999999');
    await expect(prepareAccountingDocumentEntry(form)).rejects.toThrow(
      `REDIRECT:/contabilidad?taxpayer=${taxpayerId}&period=${periodId}&borrador=1`,
    );
    expect(rpc).toHaveBeenLastCalledWith('prepare_accounting_document_entry', {
      p_document: recordId, p_period: periodId, p_base_account: baseAccount, p_counterpart_account: counterpart,
      p_tax_account: null, p_idempotency_key: idempotencyKey,
    });
  });

  it('solicita contabilizar una operación con RUC, periodo y clave idempotente', async () => {
    rpc.mockResolvedValueOnce({ error: null });
    const form = new FormData();
    form.set('taxpayer_id', taxpayerId);
    form.set('operation_id', recordId);
    form.set('period_id', periodId);
    form.set('idempotency_key', idempotencyKey);
    await expect(postFinanceOperation(form)).rejects.toThrow('REDIRECT:/contabilidad?registrado=1');
    expect(rpc).toHaveBeenCalledWith('post_finance_operation', {
      p_taxpayer: taxpayerId,
      p_operation: recordId,
      p_period: periodId,
      p_idempotency_key: idempotencyKey,
    });
  });

  it('no envía identificadores inválidos al servidor', async () => {
    const form = new FormData();
    form.set('taxpayer_id', 'incorrecto');
    form.set('operation_id', recordId);
    form.set('period_id', periodId);
    form.set('idempotency_key', idempotencyKey);
    await expect(postFinanceOperation(form)).rejects.toThrow('REDIRECT:/contabilidad?error=datos');
    expect(rpc).not.toHaveBeenCalled();
  });

  it('solicita un borrador revisable de depreciación para un periodo', async () => {
    rpc.mockResolvedValueOnce({ error: null });
    const form = new FormData();
    form.set('taxpayer_id', taxpayerId);
    form.set('asset_id', recordId);
    form.set('period_id', periodId);
    form.set('idempotency_key', idempotencyKey);
    await expect(prepareAssetDepreciation(form)).rejects.toThrow(`REDIRECT:/contabilidad?taxpayer=${taxpayerId}&period=${periodId}&borrador=1`);
    expect(rpc).toHaveBeenCalledWith('prepare_fixed_asset_depreciation', {
      p_taxpayer: taxpayerId,
      p_asset: recordId,
      p_period: periodId,
      p_idempotency_key: idempotencyKey,
    });
  });

  it('prepara ajustes balanceados en el servidor como borrador', async () => {
    rpc.mockResolvedValueOnce({ error: null });
    const form = new FormData();
    form.set('taxpayer_id', taxpayerId); form.set('period_id', periodId);
    form.set('debit_account_id', '55555555-5555-4555-8555-555555555555');
    form.set('credit_account_id', '66666666-6666-4666-8666-666666666666');
    form.set('idempotency_key', idempotencyKey); form.set('entry_date', '2026-07-01');
    form.set('memo', 'Ajuste ficticio'); form.set('amount', '125.50');
    await expect(prepareManualAdjustment(form)).rejects.toThrow('REDIRECT:/contabilidad?borrador=1');
    expect(rpc).toHaveBeenCalledWith('prepare_accounting_journal', expect.objectContaining({
      p_source_type: 'adjustment', p_source_id: idempotencyKey,
      p_lines: [
        { account_id: '55555555-5555-4555-8555-555555555555', description: 'Ajuste ficticio', debit: '125.50', credit: '0' },
        { account_id: '66666666-6666-4666-8666-666666666666', description: 'Ajuste ficticio', debit: '0', credit: '125.50' },
      ],
    }));
  });

  it('usa RPC revisables para contabilizar, revertir y recibir comprobantes', async () => {
    rpc.mockResolvedValue({ error: null });
    const post = new FormData(); post.set('entry_id', recordId);
    await expect(postAccountingDraft(post)).rejects.toThrow('REDIRECT:/contabilidad?contabilizado=1');
    const reverse = new FormData(); reverse.set('entry_id', recordId); reverse.set('period_id', periodId);
    reverse.set('idempotency_key', idempotencyKey); reverse.set('entry_date', '2026-07-02'); reverse.set('reason', 'Corrección ficticia');
    await expect(reverseAccountingEntry(reverse)).rejects.toThrow('REDIRECT:/contabilidad?reversado=1');
    const document = new FormData();
    document.set('id', idempotencyKey); document.set('taxpayer_id', taxpayerId); document.set('kind', 'purchase');
    document.set('document_type', 'F001'); document.set('series', 'F001'); document.set('number', '00000001');
    document.set('issue_date', '2026-07-03'); document.set('counterparty', 'Proveedor ficticio'); document.set('amount', '20.00');
    document.set('counterparty_tax_id', '20999999991');
    await expect(registerAccountingDocument(document)).rejects.toThrow('REDIRECT:/contabilidad?documento=1');
    expect(rpc).toHaveBeenCalledTimes(3);
  });

  it('prepara provisiones revisables y solicita cierre auditado de periodo', async () => {
    rpc.mockResolvedValue({ error: null });
    const provision = new FormData();
    provision.set('id', idempotencyKey); provision.set('taxpayer_id', taxpayerId); provision.set('period_id', periodId);
    provision.set('entry_date', '2026-07-01'); provision.set('description', 'Provisión ficticia'); provision.set('amount', '80.00');
    provision.set('due_date', '2026-08-01'); provision.set('expense_account_id', '55555555-5555-4555-8555-555555555555');
    provision.set('liability_account_id', '66666666-6666-4666-8666-666666666666'); provision.set('idempotency_key', recordId);
    await expect(prepareAccountingProvision(provision)).rejects.toThrow('REDIRECT:/contabilidad?borrador=1');
    const close = new FormData(); close.set('taxpayer_id', taxpayerId); close.set('period_id', periodId); close.set('reason', 'Cierre ficticio');
    await expect(closeAccountingPeriod(close)).rejects.toThrow('REDIRECT:/contabilidad?cerrado=1');
    expect(rpc).toHaveBeenNthCalledWith(1, 'prepare_accounting_provision', expect.objectContaining({
      p_taxpayer: taxpayerId, p_amount: '80.00', p_expense_account: '55555555-5555-4555-8555-555555555555',
    }));
    expect(rpc).toHaveBeenNthCalledWith(2, 'close_accounting_period', {
      p_taxpayer: taxpayerId, p_period: periodId, p_reason: 'Cierre ficticio',
    });
  });
});
