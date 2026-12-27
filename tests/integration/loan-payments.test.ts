import { beforeEach, describe, expect, it, vi } from 'vitest';

const auth = vi.hoisted(() => ({ getUser: vi.fn(), mfa: { getAuthenticatorAssuranceLevel: vi.fn() } }));
const rpc = vi.hoisted(() => vi.fn());
vi.mock('@/lib/supabase/server', () => ({ createClient: vi.fn(async () => ({ auth, rpc })) }));
vi.mock('next/navigation', () => ({ redirect: (path: string) => { throw new Error(`REDIRECT:${path}`); } }));

import { recordLoanCashEvent, requestLoanScheduleExtension, requestPrincipalCoverage, reviewLoanScheduleExtension, reviewPrincipalCoverage, reverseLoanCashEvent } from '@/modules/capital/collections/actions';

const contract = '11111111-1111-4111-8111-111111111111';
const schedule = '22222222-2222-4222-8222-222222222222';
const account = '33333333-3333-4333-8333-333333333333';
const category = '44444444-4444-4444-8444-444444444444';
const investor = '55555555-5555-4555-8555-555555555555';
const id = '66666666-6666-4666-8666-666666666666';
const makeForm = (values: Record<string, string>) => { const form = new FormData(); for (const [key, value] of Object.entries(values)) form.set(key, value); return form; };

describe('cobranzas y liquidaciones de Capital', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    auth.getUser.mockResolvedValue({ data: { user: { id: 'cash-manager' } } });
    auth.mfa.getAuthenticatorAssuranceLevel.mockResolvedValue({ data: { currentLevel: 'aal2' } });
    rpc.mockResolvedValue({ data: id, error: null });
  });

  it('manda el interés y principal cobrados como una operación de ingreso', async () => {
    const form = makeForm({ contract_id: contract, schedule_id: schedule, event_type: 'borrower_collection', account_id: account, category_id: category, interest_amount: '2500', principal_amount: '0', reference: 'recibo 01', occurred_on: '2026-07-01' });
    await expect(recordLoanCashEvent(form)).rejects.toThrow(`REDIRECT:/capital/cobranzas?contrato=${contract}&registrado=1`);
    expect(rpc).toHaveBeenLastCalledWith('record_loan_cash_event', expect.objectContaining({ p_contract: contract, p_schedule: schedule, p_event_type: 'borrower_collection', p_interest: '2500', p_principal: '0', p_account: account, p_category: category, p_occurred_at: '2026-07-01T12:00:00-05:00' }));
  });

  it('rechaza pagos con importe inválido sin llamar al RPC', async () => {
    await expect(recordLoanCashEvent(makeForm({ contract_id: contract, schedule_id: schedule, event_type: 'investor_interest_settlement', account_id: account, category_id: category, person_id: investor, amount: '-30', reference: 'ref 1', occurred_on: '2026-07-01' }))).rejects.toThrow('REDIRECT:/capital/cobranzas?error=datos');
    expect(rpc).not.toHaveBeenCalled();
  });

  it('solicita cobertura de principal con referencia y límite', async () => {
    await expect(requestPrincipalCoverage(makeForm({ contract_id: contract, schedule_id: schedule, maximum_amount: '10000', agreement_reference: 'agreement 01' }))).rejects.toThrow(`REDIRECT:/capital/cobranzas?contrato=${contract}&cobertura=solicitada`);
    expect(rpc).toHaveBeenLastCalledWith('request_loan_principal_coverage', expect.objectContaining({ p_contract: contract, p_schedule: schedule, p_maximum: '10000', p_reference: 'agreement 01' }));
  });

  it('manda una decisión de cobertura a la aprobación independiente', async () => {
    await expect(reviewPrincipalCoverage(makeForm({ coverage_id: id, status: 'approved' }))).rejects.toThrow('REDIRECT:/capital/cobranzas?cobertura=revisada');
    expect(rpc).toHaveBeenLastCalledWith('review_loan_principal_coverage', { p_coverage: id, p_status: 'approved', p_note: null });
  });

  it('registra el reverso con motivo obligatorio', async () => {
    await expect(reverseLoanCashEvent(makeForm({ event_id: id, reason: 'duplicado bancario' }))).rejects.toThrow('REDIRECT:/capital/cobranzas?reversado=1');
    expect(rpc).toHaveBeenLastCalledWith('reverse_loan_cash_event', expect.objectContaining({ p_event: id, p_reason: 'duplicado bancario', p_reversal_id: expect.any(String) }));
  });

  it('solicita una prórroga con fecha posterior y acuerdo referido', async () => {
    await expect(requestLoanScheduleExtension(makeForm({ schedule_id: schedule, requested_due_date: '2026-09-15', agreement_reference: 'agreement 01' }))).rejects.toThrow('REDIRECT:/capital/cobranzas?extension=solicitada');
    expect(rpc).toHaveBeenLastCalledWith('request_loan_schedule_extension', expect.objectContaining({ p_schedule: schedule, p_due_date: '2026-09-15', p_reference: 'agreement 01' }));
  });

  it('manda revisión de prórroga al control independiente', async () => {
    await expect(reviewLoanScheduleExtension(makeForm({ extension_id: id, status: 'approved' }))).rejects.toThrow('REDIRECT:/capital/cobranzas?extension=revisada');
    expect(rpc).toHaveBeenLastCalledWith('review_loan_schedule_extension', { p_extension: id, p_status: 'approved', p_note: null });
  });

  it('bloquea cambios financieros si falta MFA de nivel 2', async () => {
    auth.mfa.getAuthenticatorAssuranceLevel.mockResolvedValue({ data: { currentLevel: 'aal1' } });
    await expect(reverseLoanCashEvent(makeForm({ event_id: id, reason: 'duplicado bancario' }))).rejects.toThrow('REDIRECT:/capital/cobranzas?error=permiso');
    expect(rpc).toHaveBeenCalledTimes(2);
  });
});
