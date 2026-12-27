import { beforeEach, describe, expect, it, vi } from 'vitest';

const auth = vi.hoisted(() => ({ getUser: vi.fn() }));
const rpc = vi.hoisted(() => vi.fn());
const from = vi.hoisted(() => vi.fn());
vi.mock('@/lib/supabase/server', () => ({ createClient: vi.fn(async () => ({ auth, rpc, from })) }));
vi.mock('next/navigation', () => ({ redirect: (path: string) => { throw new Error(`REDIRECT:${path}`); } }));
import { createFollowUp, createProspect, updateOpportunityStage } from '@/modules/crm/actions';

describe('CRM comercial', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    auth.getUser.mockResolvedValue({ data: { user: { id: 'assigned-user' } } });
  });

  it('valida el vínculo entre tipo y número de documento', async () => {
    const form = new FormData();
    form.set('company_id', '22222222-2222-4222-8222-222222222222');
    form.set('full_name', 'Persona de prueba');
    form.set('document_type', 'DNI');
    await expect(createProspect(form)).rejects.toThrow('REDIRECT:/comercial?error=datos');
    expect(rpc).not.toHaveBeenCalled();
  });

  it('mapea un documento duplicado a un conflicto comprensible', async () => {
    rpc.mockResolvedValueOnce({ error: { code: '23505' } });
    const form = new FormData();
    form.set('company_id', '22222222-2222-4222-8222-222222222222');
    form.set('full_name', 'Persona de prueba');
    form.set('document_type', 'DNI'); form.set('document_number', '12345678');
    await expect(createProspect(form)).rejects.toThrow('REDIRECT:/comercial?error=duplicado');
  });

  it('responde al intento de cambiar una oportunidad no autorizada', async () => {
    const chain = { update: vi.fn(() => chain), eq: vi.fn(() => ({ error: null, count: 0 })) };
    from.mockReturnValue(chain);
    const form = new FormData();
    form.set('opportunity_id', '11111111-1111-4111-8111-111111111111'); form.set('stage', 'won');
    await expect(updateOpportunityStage(form)).rejects.toThrow('REDIRECT:/comercial?error=permiso');
  });

  it('interpreta la hora de seguimiento como hora local de Lima', async () => {
    rpc.mockResolvedValueOnce({ error: null });
    const form = new FormData();
    form.set('prospect_id', '11111111-1111-4111-8111-111111111111'); form.set('task_title', 'Llamar mañana'); form.set('due_at', '2026-12-30T09:30');
    await expect(createFollowUp(form)).rejects.toThrow('REDIRECT:/comercial?seguimiento=1');
    expect(rpc).toHaveBeenCalledWith('create_follow_up', expect.objectContaining({ p_due_at: '2026-12-30T09:30:00-05:00' }));
  });
});
