import { beforeEach, describe, expect, it, vi } from 'vitest';

const auth = vi.hoisted(() => ({ getUser: vi.fn() }));
const rpc = vi.hoisted(() => vi.fn());
vi.mock('@/lib/supabase/server', () => ({ createClient: vi.fn(async () => ({ auth, rpc })) }));
vi.mock('next/navigation', () => ({ redirect: (path: string) => { throw new Error(`REDIRECT:${path}`); } }));

import { activateSaasPlan, createSaasPlan, createSaasSubscription, createSaasTicket, recordSaasPayment, renewSaasSubscription, setSaasSubscriptionStatus, updateSaasTicket } from '@/modules/saas/actions';

const id = '11111111-1111-4111-8111-111111111111';
const company = '22222222-2222-4222-8222-222222222222';
const plan = '33333333-3333-4333-8333-333333333333';
const sub = '44444444-4444-4444-8444-444444444444';
const term = '55555555-5555-4555-8555-555555555555';
const contract = '66666666-6666-4666-8666-666666666666';
const actor = '77777777-7777-4777-8777-777777777777';
const makeForm = (values: Record<string,string>) => { const form = new FormData(); for (const [key,value] of Object.entries(values)) form.set(key,value); return form; };

describe('SaaS, renovaciones y soporte', () => {
  beforeEach(() => { vi.clearAllMocks(); auth.getUser.mockResolvedValue({ data: { user: { id: actor } } }); rpc.mockResolvedValue({ data: id, error: null }); });

  it('crea una versión de plan en borrador con características JSON', async () => {
    const form = makeForm({ id, company_id: company, plan_code: 'BASICO', name: 'Plan Básico', description: 'Servicio de facturación', currency: 'PEN', billing_period: 'monthly', amount: '120.50', features: '{"users":3}' });
    await expect(createSaasPlan(form)).rejects.toThrow(`REDIRECT:/saas?empresa=${company}&plan=creado`);
    expect(rpc).toHaveBeenCalledWith('create_saas_plan', expect.objectContaining({ p_id: id, p_company: company, p_code: 'BASICO', p_amount: '120.50', p_features: { users: 3 } }));
  });

  it('rechaza JSON malformado antes de consultar al servidor', async () => {
    const form = makeForm({ id, company_id: company, plan_code: 'BASICO', name: 'Plan', currency: 'PEN', billing_period: 'monthly', amount: '120', features: '{' });
    await expect(createSaasPlan(form)).rejects.toThrow('REDIRECT:/saas?error=datos');
    expect(rpc).not.toHaveBeenCalled();
  });

  it('activa un borrador solicitando al RPC su versionado atómico', async () => {
    await expect(activateSaasPlan(makeForm({ plan_id: plan }))).rejects.toThrow('REDIRECT:/saas?plan=activado');
    expect(rpc).toHaveBeenCalledWith('activate_saas_plan', { p_plan: plan });
  });

  it('formaliza con contrato ganado, plan y responsable explícitos', async () => {
    const form = makeForm({ id, company_id: company, contract_id: contract, plan_id: plan, responsible_id: actor, starts_on: '2026-12-25', ends_on: '2027-01-24', payment_due_on: '2026-12-25', amount: '120.50' });
    await expect(createSaasSubscription(form)).rejects.toThrow(`REDIRECT:/saas?empresa=${company}&suscripcion=creada`);
    expect(rpc).toHaveBeenCalledWith('create_saas_subscription', expect.objectContaining({ p_contract: contract, p_plan: plan, p_amount: '120.50' }));
  });

  it('renueva una suscripción por RPC conservando las versiones anteriores', async () => {
    await expect(renewSaasSubscription(makeForm({ subscription_id: sub, plan_id: plan, starts_on: '2027-01-25', ends_on: '2027-02-24', payment_due_on: '2027-01-25', amount: '140.00' }))).rejects.toThrow('REDIRECT:/saas?renovacion=registrada');
    expect(rpc).toHaveBeenCalledWith('renew_saas_subscription', expect.objectContaining({ p_id: sub, p_plan: plan, p_starts: '2027-01-25', p_amount: '140.00' }));
  });

  it('registra pago con idempotencia y fecha interpretada en Lima', async () => {
    const form = makeForm({ id, idempotency_key: actor, subscription_id: sub, term_id: term, account_id: plan, category_id: contract, amount: '50.00', reference: 'transferencia 110', paid_on: '2026-12-25' });
    await expect(recordSaasPayment(form)).rejects.toThrow('REDIRECT:/saas?pago=registrado');
    expect(rpc).toHaveBeenCalledWith('record_saas_payment', expect.objectContaining({ p_key: actor, p_amount: '50.00', p_paid_at: '2026-12-25T12:00:00-05:00' }));
  });

  it('convierte fecha y hora local de compromiso de soporte a zona Lima', async () => {
    const form = makeForm({ id, subscription_id: sub, title: 'No carga el portal', description: 'El cliente indica que no carga la vista de facturas.', channel: 'email', category: 'Acceso', priority: 'high', assigned_to: actor, due_at: '2026-12-26T14:30' });
    await expect(createSaasTicket(form)).rejects.toThrow('REDIRECT:/saas?ticket=creado');
    expect(rpc).toHaveBeenCalledWith('create_saas_ticket', expect.objectContaining({ p_due_at: '2026-12-26T14:30:00-05:00' }));
  });

  it('exige motivo al cambiar estado del servicio en el CRM', async () => {
    await expect(setSaasSubscriptionStatus(makeForm({ subscription_id: sub, status: 'suspended', reason: 'Solicitud del cliente' }))).rejects.toThrow('REDIRECT:/saas?estado=actualizado');
    expect(rpc).toHaveBeenCalledWith('set_saas_subscription_status', { p_subscription: sub, p_status: 'suspended', p_note: 'Solicitud del cliente' });
  });

  it('guarda seguimiento y responsable del ticket mediante RPC autorizado', async () => {
    await expect(updateSaasTicket(makeForm({ ticket_id: id, status: 'resolved', assigned_to: actor, note: 'Se envió solución y el cliente confirmó.' }))).rejects.toThrow('REDIRECT:/saas?ticket=actualizado');
    expect(rpc).toHaveBeenCalledWith('update_saas_ticket', { p_ticket: id, p_status: 'resolved', p_assigned: actor, p_note: 'Se envió solución y el cliente confirmó.' });
  });
});
