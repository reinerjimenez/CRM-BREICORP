import { createClient } from '@/lib/supabase/server';

export async function GET(_request: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(id)) return new Response(null, { status: 404 });
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return Response.json({ error: { code: 'UNAUTHENTICATED', message: 'Se requiere una sesión.' } }, { status: 401 });
  const { data: document } = await supabase.from('documents').select('bucket_id, object_path').eq('id', id).eq('status', 'active').maybeSingle();
  if (!document) return new Response(null, { status: 404 });
  const { data, error } = await supabase.storage.from(document.bucket_id).createSignedUrl(document.object_path, 60);
  if (error || !data?.signedUrl) return Response.json({ error: { code: 'DOCUMENT_UNAVAILABLE', message: 'No se pudo preparar el documento.' } }, { status: 500 });
  return Response.redirect(data.signedUrl, 302);
}
