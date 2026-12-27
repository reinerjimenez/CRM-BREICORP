import { beforeEach, describe, expect, it, vi } from 'vitest';

const auth = vi.hoisted(() => ({ getUser: vi.fn() }));
const rpc = vi.hoisted(() => vi.fn());
vi.mock('@/lib/supabase/server', () => ({ createClient: vi.fn(async () => ({ auth, rpc })) }));
vi.mock('next/navigation', () => ({ redirect: (path: string) => { throw new Error(`REDIRECT:${path}`); } }));
import { approveTaxRule, prepareTaxWorkpaper, recordTaxFiling, saveTaxRule } from '@/modules/accounting/tax/actions';

const taxpayer = '11111111-1111-4111-8111-111111111111';
const period = '22222222-2222-4222-8222-222222222222';
const id = '33333333-3333-4333-8333-333333333333';
const regime = '44444444-4444-4444-8444-444444444444';

describe('libros e impuestos', () => {
  beforeEach(() => { vi.clearAllMocks(); auth.getUser.mockResolvedValue({ data: { user: { id: 'tax-user' } } }); rpc.mockResolvedValue({ error: null }); });

  it('guarda la regla como borrador con parámetros y fuente', async () => {
    const form = new FormData();
    form.set('taxpayer_id', taxpayer); form.set('rule_code', 'demo.igv'); form.set('rule_name', 'Regla de prueba');
    form.set('regime_id', regime); form.set('valid_from', '2026-01-01'); form.set('source_reference', 'Referencia fiscal ficticia');
    form.set('parameters', '{"rate":18}'); form.set('required_parameters', 'rate');
    await expect(saveTaxRule(form)).rejects.toThrow(`REDIRECT:/contabilidad/tributario?taxpayer=${taxpayer}&guardado=1`);
    expect(rpc).toHaveBeenCalledWith('save_accounting_tax_rule_in_regime', expect.objectContaining({ p_taxpayer: taxpayer, p_regime: regime, p_parameters: { rate: 18 }, p_required: ['rate'] }));
  });

  it('rechaza JSON inválido antes de llamar al servidor', async () => {
    const form = new FormData(); form.set('taxpayer_id', taxpayer); form.set('regime_id', regime); form.set('rule_code', 'demo.igv'); form.set('rule_name', 'Regla');
    form.set('valid_from', '2026-01-01'); form.set('source_reference', 'Referencia fiscal'); form.set('parameters', '{');
    await expect(saveTaxRule(form)).rejects.toThrow('REDIRECT:/contabilidad/tributario?error=datos');
    expect(rpc).not.toHaveBeenCalled();
  });

  it('solicita la aprobación independiente de la regla', async () => {
    const form = new FormData(); form.set('taxpayer_id', taxpayer); form.set('rule_id', id);
    await expect(approveTaxRule(form)).rejects.toThrow(`REDIRECT:/contabilidad/tributario?taxpayer=${taxpayer}&aprobada=1`);
    expect(rpc).toHaveBeenCalledWith('approve_accounting_tax_rule', { p_rule: id });
  });

  it('prepara papel de trabajo usando código y periodo, sin enviar una tasa del navegador', async () => {
    const form = new FormData(); form.set('taxpayer_id', taxpayer); form.set('period_id', period); form.set('regime_id', regime); form.set('rule_code', 'demo.igv'); form.set('base_amount', '100.00');
    await expect(prepareTaxWorkpaper(form)).rejects.toThrow(`REDIRECT:/contabilidad/tributario?taxpayer=${taxpayer}&papel=1`);
    expect(rpc).toHaveBeenCalledWith('prepare_accounting_tax_workpaper_for_regime', { p_taxpayer: taxpayer, p_period: period, p_regime: regime, p_rule_code: 'demo.igv', p_base: '100.00' });
  });

  it('registra constancia y pago solo con referencias explícitas', async () => {
    const form = new FormData(); form.set('taxpayer_id', taxpayer); form.set('period_id', period); form.set('filing_code', 'libro-demo');
    form.set('evidence_reference', 'Constancia ficticia 001'); form.set('filed_at', '2026-12-20T12:00');
    await expect(recordTaxFiling(form)).rejects.toThrow(`REDIRECT:/contabilidad/tributario?taxpayer=${taxpayer}&constancia=1`);
    expect(rpc).toHaveBeenCalledWith('record_accounting_tax_filing', expect.objectContaining({ p_taxpayer: taxpayer, p_period: period, p_evidence: 'Constancia ficticia 001', p_payment_reference: null }));
  });
});
