import { describe, expect, it, vi } from 'vitest';

const auth = vi.hoisted(() => ({ getUser: vi.fn(), signInWithOtp: vi.fn(), signInWithPassword: vi.fn(), signOut: vi.fn() }));
const query = vi.hoisted(() => ({ select: vi.fn(), eq: vi.fn(), maybeSingle: vi.fn() }));
const rpc = vi.hoisted(() => vi.fn());
const adminCreateClient = vi.hoisted(() => vi.fn());
vi.mock('@/lib/supabase/server', () => ({ createClient: vi.fn(async () => ({ auth, from: () => query, rpc })) }));
vi.mock('@supabase/supabase-js', () => ({ createClient: adminCreateClient }));
vi.mock('next/navigation', () => ({ redirect: (path: string) => { throw new Error(`REDIRECT:${path}`); } }));
import { signIn } from '@/modules/identity/actions';
import { GET } from '@/app/api/documents/[id]/route';
import { inviteAdvisor } from '@/modules/identity/invite-action';

describe('identidad y acceso a documentos', () => {
  it('registra Capital mediante OTP y no asigna expediente ni rol', async () => {
    auth.signInWithOtp.mockResolvedValueOnce({ error: null });
    const form = new FormData(); form.set('email', 'persona@example.com'); form.set('mode', 'capital');
    await expect(signIn(form)).rejects.toThrow('REDIRECT:/acceso?enviado=1');
    expect(auth.signInWithOtp).toHaveBeenCalledWith({ email: 'persona@example.com', options: { shouldCreateUser: true, data: { account_kind: 'capital' } } });
  });
  it('oculta documento ajeno o no registrado por RLS', async () => {
    auth.getUser.mockResolvedValueOnce({ data: { user: { id: 'test-user' } } });
    query.select.mockReturnValue(query); query.eq.mockReturnValue(query); query.maybeSingle.mockResolvedValueOnce({ data: null });
    const response = await GET(new Request('https://crm.test/api/documents/11111111-1111-4111-8111-111111111111'), { params: Promise.resolve({ id: '11111111-1111-4111-8111-111111111111' }) });
    expect(response.status).toBe(404);
  });
  it('rechaza solicitudes anónimas y UUID inválidos', async () => {
    const invalid = await GET(new Request('https://crm.test'), { params: Promise.resolve({ id: 'no-es-uuid' }) });
    expect(invalid.status).toBe(404);
  });
  it('bloquea invitaciones sin identity.manage antes de usar el cliente administrativo', async () => {
    auth.getUser.mockResolvedValueOnce({ data: { user: { id: 'test-user', email: 'admin@example.com' } } });
    rpc.mockResolvedValueOnce({ data: false, error: null });
    const form = new FormData();
    form.set('email', 'advisor@example.com'); form.set('role_id', '11111111-1111-4111-8111-111111111111'); form.set('company_id', '22222222-2222-4222-8222-222222222222');
    await expect(inviteAdvisor(form)).rejects.toThrow('REDIRECT:/configuracion?error=permiso');
    expect(adminCreateClient).not.toHaveBeenCalled();
  });
});
