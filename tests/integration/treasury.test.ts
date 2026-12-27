import { beforeEach, describe, expect, it, vi } from 'vitest';

const auth = vi.hoisted(() => ({ getUser: vi.fn() }));
const rpc = vi.hoisted(() => vi.fn());
vi.mock('@/lib/supabase/server', () => ({ createClient: vi.fn(async () => ({ auth, rpc })) }));
vi.mock('next/navigation', () => ({ redirect: (path: string) => { throw new Error(`REDIRECT:${path}`); } }));
import { recordMovement } from '@/modules/finance/actions';

describe('tesorería', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    auth.getUser.mockResolvedValue({ data: { user: { id: 'finance-user' } } });
  });

  it('envía el importe decimal y clave idempotente a la transacción', async () => {
    rpc.mockResolvedValueOnce({ error: null });
    const form = new FormData();
    form.set('idempotency_key', '11111111-1111-4111-8111-111111111111');
    form.set('company_id', '22222222-2222-4222-8222-222222222222');
    form.set('account_id', '33333333-3333-4333-8333-333333333333');
    form.set('operation_type', 'expense'); form.set('amount', '125.50');
    form.set('category_id', '44444444-4444-4444-8444-444444444444');
    await expect(recordMovement(form)).rejects.toThrow('REDIRECT:/finanzas?registrado=1');
    expect(rpc).toHaveBeenCalledWith('record_finance_operation', expect.objectContaining({ p_amount: '125.50', p_idempotency_key: '11111111-1111-4111-8111-111111111111' }));
  });

  it('deniega formularios con cuenta o importe inválidos', async () => {
    const form = new FormData();
    form.set('idempotency_key', 'mal'); form.set('company_id', 'mal'); form.set('account_id', 'mal');
    form.set('operation_type', 'expense'); form.set('amount', '-4');
    await expect(recordMovement(form)).rejects.toThrow('REDIRECT:/finanzas?error=datos');
    expect(rpc).not.toHaveBeenCalled();
  });
});
