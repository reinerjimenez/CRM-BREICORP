import 'server-only';
import { createClient } from '@/lib/supabase/server';

export async function getAccessibleDocument(id: string) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return { user: null, document: null };
  const { data: document } = await supabase.from('documents').select('id, owner_id, company_id, taxpayer_id, resource_type, resource_id, object_path, bucket_id, status').eq('id', id).eq('status', 'active').maybeSingle();
  return { user, document };
}
