'use server';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

export async function signIn(formData: FormData) {
  const email = String(formData.get('email') ?? '').trim().toLowerCase();
  const password = String(formData.get('password') ?? '');
  const mode = formData.get('mode');
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) redirect('/acceso?error=datos');
  const supabase = await createClient();
  if (mode === 'capital') {
    const { error } = await supabase.auth.signInWithOtp({ email, options: { shouldCreateUser: true, data: { account_kind: 'capital' } } });
    if (error) redirect('/acceso?error=envio');
    redirect('/acceso?enviado=1');
  }
  if (password.length < 8 || password.length > 128) redirect('/acceso?error=datos');
  const { error } = await supabase.auth.signInWithPassword({ email, password });
  if (error) redirect('/acceso?error=credenciales');
  redirect('/inicio');
}

export async function signOut() {
  const supabase = await createClient();
  await supabase.auth.signOut();
  redirect('/acceso');
}
