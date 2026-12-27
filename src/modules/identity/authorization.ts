import 'server-only';
import { createClient } from '@/lib/supabase/server';

export async function hasIdentityManagementPermission() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return false;
  const { data, error } = await supabase.rpc('has_permission', { required_permission: 'identity.manage' });
  return !error && data === true;
}
