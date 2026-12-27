import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { hasIdentityManagementPermission } from '@/modules/identity/authorization';
import { MfaEnrollment } from '@/modules/identity/mfa-enrollment';

export default async function MfaPage() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  if (!await hasIdentityManagementPermission()) redirect('/acceso?error=permiso');
  const { data, error } = await supabase.auth.mfa.listFactors();
  if (error) return <main className="auth-page"><p role="alert">No se pudo consultar tu autenticador. Recarga la página.</p></main>;
  return <main className="auth-page"><MfaEnrollment existingFactorId={data.totp[0]?.id} /></main>;
}
