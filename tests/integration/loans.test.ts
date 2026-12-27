import { beforeEach, describe, expect, it, vi } from 'vitest';

const auth = vi.hoisted(() => ({ getUser: vi.fn(), mfa: { getAuthenticatorAssuranceLevel: vi.fn() } }));
const rpc = vi.hoisted(() => vi.fn());
vi.mock('@/lib/supabase/server', () => ({ createClient: vi.fn(async () => ({ auth, rpc })) }));
vi.mock('next/navigation', () => ({ redirect: (path: string) => { throw new Error(`REDIRECT:${path}`); } }));

import { activateLoanContract, addLoanInvestor, createLoanContract, recordDisbursement, reviewDisbursement } from '@/modules/capital/loans/actions';

const contract = '33333333-3333-4333-8333-333333333333';
const application = '11111111-1111-4111-8111-111111111111';
const proposal = '22222222-2222-4222-8222-222222222222';
const investor = '44444444-4444-4444-8444-444444444444';
const evidence = '55555555-5555-4555-8555-555555555555';

function form(values: Record<string, string>) {
  const result = new FormData();
  for (const [key, value] of Object.entries(values)) result.set(key, value);
  return result;
}

describe('formalizaciÃ³n y desembolso de crÃ©ditos', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    auth.getUser.mockResolvedValue({ data: { user: { id: 'manager-user' } } });
    auth.mfa.getAuthenticatorAssuranceLevel.mockResolvedValue({ data: { currentLevel: 'aal2' } });
    rpc.mockResolvedValue({ data: contract, error: null });
  });

  it('crea contrato aprobado con el plazo solicitado', async () => {
    await expect(createLoanContract(form({ application_id: application, proposal_id: proposal, term_months: '12' })))
      .rejects.toThrow(`REDIRECT:/capital/creditos?contrato=${contract}`);
    expect(rpc).toHaveBeenCalledWith('create_loan_contract', { p_application: application, p_proposal: proposal, p_term_months: 12 });
  });

  it('rechaza plazo invÃ¡lido antes de llamar al servidor', async () => {
    await expect(createLoanContract(form({ application_id: application, proposal_id: proposal, term_months: '0' })))
      .rejects.toThrow('REDIRECT:/capital/creditos?error=datos');
    expect(rpc).not.toHaveBeenCalled();
  });

  it('registra aporte y exige permisos mÃ¡s MFA aal2', async () => {
    await expect(addLoanInvestor(form({ contract_id: contract, person_id: investor, contribution_amount: '30000', monthly_rate: '4' })))
      .rejects.toThrow(`REDIRECT:/capital/creditos?contrato=${contract}&aporte=1`);
    expect(rpc).toHaveBeenCalledWith('add_loan_contract_investor', { p_contract: contract, p_person: investor, p_contribution: '30000', p_monthly_rate: '4' });
  });

  it('no acepta un desembolso de importe cero', async () => {
    await expect(recordDisbursement(form({ contract_id: contract, amount: '0', evidence_reference: 'recibo 10', disbursed_at: '2026-06-01' })))
      .rejects.toThrow('REDIRECT:/capital/creditos?error=datos');
    expect(rpc).not.toHaveBeenCalled();
  });

  it('registra evidencia y manda la revisiÃ³n independiente al RPC', async () => {
    await expect(recordDisbursement(form({ contract_id: contract, amount: '50000', evidence_reference: 'recibo 10', disbursed_at: '2026-06-01' })))
      .rejects.toThrow(`REDIRECT:/capital/creditos?contrato=${contract}&evidencia=1`);
    expect(rpc).toHaveBeenCalledWith('record_loan_disbursement_evidence', { p_contract: contract, p_amount: '50000', p_disbursed_at: '2026-06-01', p_reference: 'recibo 10', p_document: null });

    rpc.mockResolvedValueOnce({ data: true, error: null });
    await expect(reviewDisbursement(form({ evidence_id: evidence, status: 'verified' })))
      .rejects.toThrow('REDIRECT:/capital/creditos?evidencia_revisada=1');
    expect(rpc).toHaveBeenLastCalledWith('review_loan_disbursement', { p_evidence: evidence, p_status: 'verified', p_note: null });
  });

  it('envÃ­a la fecha de primer vencimiento para activar el cronograma', async () => {
    await expect(activateLoanContract(form({ contract_id: contract, first_due_date: '2026-07-31' })))
      .rejects.toThrow(`REDIRECT:/capital/creditos?contrato=${contract}&activado=1`);
    expect(rpc).toHaveBeenCalledWith('activate_loan_contract', { p_contract: contract, p_first_due_date: '2026-07-31' });
  });
});
