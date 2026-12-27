import { beforeEach, describe, expect, it, vi } from 'vitest';

const auth = vi.hoisted(() => ({ getUser: vi.fn(), mfa: { getAuthenticatorAssuranceLevel: vi.fn() } }));
const rpc = vi.hoisted(() => vi.fn());
const adminClient = vi.hoisted(() => ({ auth: { admin: { inviteUserByEmail: vi.fn() } }, from: vi.fn() }));
const createAdmin = vi.hoisted(() => vi.fn());

vi.mock('@/lib/supabase/server', () => ({
  createClient: vi.fn(async () => ({
    auth,
    rpc,
    from(table: string) {
      if (table === 'role_permissions') return { select: () => ({ eq: async () => ({ data: [], error: null }) }) };
      const id = table === 'roles' ? '11111111-1111-4111-8111-111111111111' : '22222222-2222-4222-8222-222222222222';
      const chain = { select: () => chain, eq: () => chain, maybeSingle: async () => ({ data: { id } }) };
      return chain;
    },
  })),
}));
vi.mock('@supabase/supabase-js', () => ({ createClient: createAdmin }));
vi.mock('next/navigation', () => ({ redirect: (path: string) => { throw new Error(`REDIRECT:${path}`); } }));
import { inviteAdvisor } from '@/modules/identity/invite-action';

describe('invitación administrativa', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    process.env.NEXT_PUBLIC_SUPABASE_URL = 'http://127.0.0.1:55321';
    process.env.SUPABASE_SECRET_KEY = 'local-test-secret';
    process.env.APP_BASE_URL = 'http://127.0.0.1:3010';
    auth.getUser.mockResolvedValue({ data: { user: { id: 'admin-user', email: 'admin@example.test' } } });
    auth.mfa.getAuthenticatorAssuranceLevel.mockResolvedValue({ data: { currentLevel: "aal2" } });
    rpc.mockResolvedValue({ data: true, error: null });
    adminClient.auth.admin.inviteUserByEmail.mockResolvedValue({ data: { user: { id: 'advisor-user' } }, error: null });
    adminClient.from.mockReturnValue({ insert: vi.fn().mockResolvedValue({ error: null }) });
    createAdmin.mockReturnValue(adminClient);
  });

  it('invita y asigna el rol/empresa autorizados, luego registra auditoría', async () => {
    const form = new FormData();
    form.set('email', 'advisor@example.test');
    form.set('role_id', '11111111-1111-4111-8111-111111111111');
    form.set('company_id', '22222222-2222-4222-8222-222222222222');
    await expect(inviteAdvisor(form)).rejects.toThrow('REDIRECT:/configuracion?invitado=1');
    expect(adminClient.auth.admin.inviteUserByEmail).toHaveBeenCalledWith('advisor@example.test', { redirectTo: 'http://127.0.0.1:3010/auth/callback?next=/inicio' });
    expect(adminClient.from).toHaveBeenCalledWith('memberships');
    expect(adminClient.from).toHaveBeenCalledWith('audit_events');
  });
});
