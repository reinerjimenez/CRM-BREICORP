import type { ReactNode } from 'react';
import { createClient } from '@/lib/supabase/server';
import { redirect } from 'next/navigation';
import { signOut } from '@/modules/identity/actions';

export default async function PortalLayout({ children }: { children: ReactNode }) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { data: profile } = await supabase.from('profiles').select('account_status').eq('id', user.id).maybeSingle();
  if (profile?.account_status !== 'active') { await supabase.auth.signOut(); redirect('/acceso?error=cuenta'); }
  return <div className="portal-shell"><header><a className="brand" href="/portal">BREICORP CAPITAL</a><nav aria-label="Navegación del portal"><a href="/portal/capital/oportunidades">Oportunidades</a></nav><form action={signOut}><button className="signout" type="submit">Cerrar sesión</button></form></header><main>{children}</main></div>;
}
