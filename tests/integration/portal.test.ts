import { beforeEach, describe, expect, it, vi } from 'vitest';

const mfa = vi.hoisted(() => ({ getAuthenticatorAssuranceLevel: vi.fn() }));
const auth = vi.hoisted(() => ({ getUser: vi.fn(), mfa }));
const rpc = vi.hoisted(() => vi.fn());
const storage = vi.hoisted(() => ({ from: vi.fn(() => ({ upload: vi.fn(), remove: vi.fn() })) }));
vi.mock('@/lib/supabase/server', () => ({ createClient: vi.fn(async () => ({ auth, rpc, storage })) }));
vi.mock('next/navigation', () => ({ redirect: (path: string) => { throw new Error(`REDIRECT:${path}`); } }));

import { beginPortalIdentity, reviewPortalIdentity, submitPortalRequest } from '@/modules/portal/actions';

const user = '11111111-1111-4111-8111-111111111111';
const person = '22222222-2222-4222-8222-222222222222';
const makeForm = (values: Record<string, string>) => { const form = new FormData(); for (const [key, value] of Object.entries(values)) form.set(key, value); return form; };

describe('Portal de Capital', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    auth.getUser.mockResolvedValue({ data: { user: { id: user } } });
    mfa.getAuthenticatorAssuranceLevel.mockResolvedValue({ data: { currentLevel: 'aal2' } });
    rpc.mockResolvedValue({ data: 'contact_verified', error: null });
  });

  it('inicia el perfil de Capital con el contacto autenticado y roles elegidos', async () => {
    const form = new FormData(); form.set('requested_name', 'Persona solicitante'); form.append('requested_roles', 'applicant'); form.append('requested_roles', 'investor');
    await expect(beginPortalIdentity(form)).rejects.toThrow('REDIRECT:/portal?identidad=iniciada');
    expect(rpc).toHaveBeenCalledWith('begin_capital_portal_identity', { p_name: 'Persona solicitante', p_roles: ['applicant', 'investor'] });
  });

  it('exige permisos y AAL2 para revisar una identidad y enlazar una persona CRM', async () => {
    rpc.mockResolvedValueOnce({ data: true, error: null }).mockResolvedValueOnce({ data: null, error: null });
    await expect(reviewPortalIdentity(makeForm({ user_id: user, status: 'verified', person_id: person, note: '' }))).rejects.toThrow('REDIRECT:/capital/identidades?identidad=1');
    expect(rpc).toHaveBeenCalledWith('review_capital_portal_identity', { p_user: user, p_status: 'verified', p_person: person, p_note: null });
  });

  it('rechaza solicitudes de crédito sin los tres archivos privados requeridos', async () => {
    const form = makeForm({ requested_principal: '50000', currency: 'PEN', property_address: 'Av. Ejemplo 123', registry_code: 'P-555-2026', appraisal_value: '80000', appraisal_currency: 'PEN', appraisal_date: '2026-12-26', appraiser: 'Tasador de prueba' });
    await expect(submitPortalRequest(form)).rejects.toThrow('REDIRECT:/portal?error=datos');
    expect(rpc).not.toHaveBeenCalled();
    expect(storage.from).not.toHaveBeenCalled();
  });

  it('valida la forma del perfil aunque no confía en los controles del navegador', async () => {
    await expect(beginPortalIdentity(makeForm({ requested_name: 'x', requested_roles: 'admin' }))).rejects.toThrow('REDIRECT:/portal?error=datos');
    expect(rpc).not.toHaveBeenCalled();
  });
});
