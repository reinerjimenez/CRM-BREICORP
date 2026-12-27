import { beforeEach, describe, expect, it, vi } from 'vitest';

const rpc = vi.hoisted(() => vi.fn());
const auth = vi.hoisted(() => ({
  getUser: vi.fn(),
  mfa: { getAuthenticatorAssuranceLevel: vi.fn() },
}));

vi.mock('@/lib/supabase/server', () => ({
  createClient: vi.fn(async () => ({ auth, rpc })),
}));
vi.mock('next/navigation', () => ({
  redirect: (path: string) => {
    throw new Error(`REDIRECT:${path}`);
  },
}));

import {
  createCapitalOpportunity,
  createCapitalOpportunityAllocation,
  recordCapitalOpportunityInterest,
} from '@/modules/capital/marketplace/actions';

const form = (entries: Record<string, string>) => {
  const value = new FormData();
  for (const [key, entry] of Object.entries(entries)) value.set(key, entry);
  return value;
};

describe('regresiones de seguridad', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    auth.getUser.mockResolvedValue({ data: { user: null } });
    auth.mfa.getAuthenticatorAssuranceLevel.mockResolvedValue({ data: { currentLevel: 'aal1' } });
    rpc.mockResolvedValue({ data: false, error: null });
  });

  it('no permite que una persona anónima cree oportunidades internas', async () => {
    await expect(createCapitalOpportunity(form({
      id: '10000000-0000-4000-8000-000000000001',
      company_id: '20000000-0000-4000-8000-000000000001',
      internal_reference: 'FICT-001',
      assigned_to: '30000000-0000-4000-8000-000000000001',
    }))).rejects.toThrow('REDIRECT:/acceso');
    expect(rpc).not.toHaveBeenCalledWith('create_capital_opportunity', expect.anything());
  });

  it('no realiza RPC de interés si el usuario no inició sesión', async () => {
    await expect(recordCapitalOpportunityInterest(form({
      version_id: '10000000-0000-4000-8000-000000000001',
      amount: '25000',
      currency: 'PEN',
    }))).rejects.toThrow('REDIRECT:/acceso');
    expect(rpc).not.toHaveBeenCalledWith('create_capital_opportunity_interest', expect.anything());
  });

  it('exige MFA AAL2 antes de solicitar una asignación interna', async () => {
    auth.getUser.mockResolvedValue({ data: { user: { id: '40000000-0000-4000-8000-000000000001' } } });
    await expect(createCapitalOpportunityAllocation(form({
      id: '10000000-0000-4000-8000-000000000001',
      version_id: '20000000-0000-4000-8000-000000000001',
      person_id: '30000000-0000-4000-8000-000000000001',
      amount: '1000',
      currency: 'PEN',
      idempotency_key: '50000000-0000-4000-8000-000000000001',
    }))).rejects.toThrow('REDIRECT:/seguridad/mfa');
    expect(rpc).not.toHaveBeenCalledWith('create_capital_opportunity_allocation', expect.anything());
  });
});
