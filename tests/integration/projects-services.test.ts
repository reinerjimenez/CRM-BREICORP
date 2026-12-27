import { beforeEach, describe, expect, it, vi } from 'vitest';

const auth = vi.hoisted(() => ({ getUser: vi.fn() }));
const rpc = vi.hoisted(() => vi.fn());
vi.mock('@/lib/supabase/server', () => ({ createClient: vi.fn(async () => ({ auth, rpc })) }));
vi.mock('next/navigation', () => ({ redirect: (path: string) => { throw new Error(`REDIRECT:${path}`); } }));

import { approveServiceQuote, createServiceQuote, recordServicePayment, setServiceStatus } from '@/modules/services/actions';

const id = '11111111-1111-4111-8111-111111111111';
const company = '22222222-2222-4222-8222-222222222222';
const actor = '33333333-3333-4333-8333-333333333333';
const makeForm = (values: Record<string, string>) => { const form = new FormData(); for (const [key, value] of Object.entries(values)) form.set(key, value); return form; };

describe('Proyectos y servicios profesionales', () => {
  beforeEach(() => { vi.clearAllMocks(); auth.getUser.mockResolvedValue({ data: { user: { id: actor } } }); rpc.mockResolvedValue({ data: id, error: null }); });

  it('valida en servidor y crea cotización con calendario de cobro reconciliado', async () => {
    const form = makeForm({ company_id: company, service_type: 'digital_project', prospect_id: id, title: 'Portal corporativo', diagnosis: 'Renovar el sitio institucional', scope: 'Diseño, desarrollo y puesta en marcha del portal.', billing_mode: 'milestone', billing_schedule: 'Inicio | 2027-01-15 | 400.50\nEntrega | 2027-02-15 | 800.00', amount: '1200.50', currency: 'PEN', starts_on: '2026-12-26', ends_on: '2027-02-28', responsible_id: actor });
    await expect(createServiceQuote(form)).rejects.toThrow('REDIRECT:/proyectos?guardado=1');
    expect(rpc).toHaveBeenCalledWith('create_service_quote', expect.objectContaining({ p_type: 'digital_project', p_mode: 'milestone', p_amount: '1200.50', p_schedule: [{ label: 'Inicio', due_on: '2027-01-15', amount: '400.50' }, { label: 'Entrega', due_on: '2027-02-15', amount: '800.00' }] }));
  });

  it('rechaza importes y calendarios inválidos antes de llamar la base', async () => {
    await expect(createServiceQuote(makeForm({ company_id: company, service_type: 'professional', prospect_id: id, title: 'Consultoría', diagnosis: '', scope: 'Diagnóstico y acompañamiento mensual del área.', billing_mode: 'single', billing_schedule: 'Servicio | 2027-01-15 | 1.234', amount: '1.234', currency: 'PEN', starts_on: '2026-12-26', ends_on: '2027-02-28', responsible_id: actor }))).rejects.toThrow('REDIRECT:/servicios?error=datos');
    expect(rpc).not.toHaveBeenCalled();
  });

  it('aprueba usando RPC transaccional que crea contrato, caso y obligación', async () => {
    await expect(approveServiceQuote(makeForm({ quote_id: id, service_type: 'professional' }))).rejects.toThrow('REDIRECT:/servicios?guardado=1');
    expect(rpc).toHaveBeenCalledWith('approve_service_quote', expect.objectContaining({ p_quote: id, p_contract: expect.any(String), p_engagement: expect.any(String) }));
  });

  it('exige motivo y cambia estado por RPC auditado', async () => {
    await expect(setServiceStatus(makeForm({ engagement_id: id, service_type: 'digital_project', status: 'completed', note: 'Entregables aceptados por el cliente' }))).rejects.toThrow('REDIRECT:/proyectos?guardado=1');
    expect(rpc).toHaveBeenCalledWith('set_service_engagement_status', { p_engagement: id, p_status: 'completed', p_note: 'Entregables aceptados por el cliente' });
  });

  it('registra cobro en Lima a través de la integración financiera idempotente', async () => {
    await expect(recordServicePayment(makeForm({ id, idempotency_key: actor, billing_item_id: company, account_id: id, category_id: actor, amount: '100.00', reference: 'Transferencia 884', paid_on: '2026-12-26', service_type: 'professional' }))).rejects.toThrow('REDIRECT:/servicios?guardado=1');
    expect(rpc).toHaveBeenCalledWith('record_service_payment', expect.objectContaining({ p_key: actor, p_amount: '100.00', p_paid_at: '2026-12-26T12:00:00-05:00' }));
  });
});
