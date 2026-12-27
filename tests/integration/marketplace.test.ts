import { beforeEach, describe, expect, it, vi } from 'vitest';

const user = '10000000-0000-4000-8000-000000000001';
const version = '20000000-0000-4000-8000-000000000001';
const rpc = vi.hoisted(() => vi.fn());
const auth = vi.hoisted(() => ({ getUser: vi.fn(), mfa: { getAuthenticatorAssuranceLevel: vi.fn() } }));
vi.mock('@/lib/supabase/server', () => ({ createClient: vi.fn(async () => ({ auth, rpc })) }));
vi.mock('next/navigation', () => ({ redirect: (path: string) => { throw new Error(`REDIRECT:${path}`); } }));

import { createCapitalOpportunityAllocation, createCapitalOpportunityVersion, recordCapitalOpportunityInterest } from '@/modules/capital/marketplace/actions';

const form = (entries: Record<string, string>) => { const value = new FormData(); for (const [key, entry] of Object.entries(entries)) value.set(key, entry); return value; };

describe('Red de oportunidades de Capital', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    auth.getUser.mockResolvedValue({ data: { user: { id: user } } });
    auth.mfa.getAuthenticatorAssuranceLevel.mockResolvedValue({ data: { currentLevel: 'aal2' } });
    rpc.mockImplementation(async () => ({ data: null, error: null }));
  });

  it('registra manifestaciones como interés de una versión, sin reservar', async () => {
    rpc.mockImplementation(async (name: string) => name === 'create_capital_opportunity_interest' ? ({ data: version, error: null }) : ({ data: null, error: null }));
    await expect(recordCapitalOpportunityInterest(form({ version_id: version, amount: '25000', currency: 'PEN' }))).rejects.toThrow('REDIRECT:/portal/capital/oportunidades?interes=registrado');
    expect(rpc).toHaveBeenCalledWith('create_capital_opportunity_interest', { p_version: version, p_amount: '25000', p_currency: 'PEN' });
  });

  it('rechaza importes inválidos en el borde del servidor', async () => {
    await expect(recordCapitalOpportunityInterest(form({ version_id: version, amount: '-1', currency: 'PEN' }))).rejects.toThrow('REDIRECT:/portal/capital/oportunidades?error=datos');
    expect(rpc).not.toHaveBeenCalled();
  });

  it('no crea una versión pública con divulgación insuficiente', async () => {
    await expect(createCapitalOpportunityVersion(form({ opportunity_id: version, public_title: 'Ficha corta', public_summary: 'Texto corto', public_region: 'Lima', target_amount: '50000', currency: 'PEN', minimum_participation: '1000', disclosure: 'Insuficiente' }))).rejects.toThrow('REDIRECT:/capital/oportunidades?error=datos');
    expect(rpc).not.toHaveBeenCalled();
  });

  it('exige MFA AAL2 antes de proponer una asignación', async () => {
    auth.mfa.getAuthenticatorAssuranceLevel.mockResolvedValue({ data: { currentLevel: 'aal1' } });
    await expect(createCapitalOpportunityAllocation(form({ id: version, version_id: version, person_id: version, amount: '1000', currency: 'PEN', idempotency_key: version }))).rejects.toThrow('REDIRECT:/seguridad/mfa');
    expect(rpc).not.toHaveBeenCalled();
  });

  it('envía asignaciones idempotentes a la aprobación interna', async () => {
    await expect(createCapitalOpportunityAllocation(form({ id: version, version_id: version, person_id: version, amount: '1000', currency: 'PEN', idempotency_key: user }))).rejects.toThrow('REDIRECT:/capital/oportunidades?ok=asignacion');
    expect(rpc).toHaveBeenCalledWith('create_capital_opportunity_allocation', { p_id: version, p_version: version, p_person: version, p_amount: '1000', p_currency: 'PEN', p_idempotency: user });
  });
});
