import { createClient } from '@/lib/supabase/server';
import { NextResponse, type NextRequest } from 'next/server';

export async function GET(request: NextRequest) {
  const code = request.nextUrl.searchParams.get('code');
  const destination = request.nextUrl.searchParams.get('next');
  const next = destination?.startsWith('/') && !destination.startsWith('//') ? destination : '/portal';
  if (!code) return NextResponse.redirect(new URL('/acceso?error=verificacion', request.url));
  const supabase = await createClient();
  const { error } = await supabase.auth.exchangeCodeForSession(code);
  if (error) return NextResponse.redirect(new URL('/acceso?error=verificacion', request.url));
  return NextResponse.redirect(new URL(next, request.url));
}
