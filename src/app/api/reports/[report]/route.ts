import { randomUUID } from 'node:crypto';
import { NextResponse } from 'next/server';
import { reportFilterSchema } from '@/modules/reports/contracts';
import { buildReportSnapshot } from '@/modules/reports/data';
import { exportReport } from '@/modules/reports/exports';
import { createClient } from '@/lib/supabase/server';

export const dynamic = 'force-dynamic';
export const revalidate = 0;

const privateHeaders = { 'Cache-Control': 'private, no-store, max-age=0', Vary: 'Cookie, Authorization' };

export async function GET(request: Request, context: { params: Promise<{ report: string }> }) {
  const requestId = randomUUID();
  try {
    const { report: reportName } = await context.params;
    if (reportName !== 'resumen') return NextResponse.json({ error: { code: 'NOT_FOUND', message: 'Reporte no disponible.', requestId } }, { status: 404, headers: privateHeaders });
    const url = new URL(request.url);
    const parsed = reportFilterSchema.safeParse({ from: url.searchParams.get('from'), to: url.searchParams.get('to'), company: url.searchParams.get('company') || undefined, department: url.searchParams.get('department') || undefined, taxpayer: url.searchParams.get('taxpayer') || undefined });
    if (!parsed.success) return NextResponse.json({ error: { code: 'INVALID_FILTER', message: 'Revisa las fechas, empresa y área seleccionadas.', requestId } }, { status: 422, headers: privateHeaders });
    const supabase = await createClient();
    const { data: { user } } = await supabase.auth.getUser();
    if (!user) return NextResponse.json({ error: { code: 'UNAUTHENTICATED', message: 'Inicia sesión para consultar el reporte.', requestId } }, { status: 401, headers: privateHeaders });
    const [{ data: profile }, assurance] = await Promise.all([
      supabase.from('profiles').select('account_status').eq('id', user.id).maybeSingle(),
      supabase.auth.mfa.getAuthenticatorAssuranceLevel(),
    ]);
    if (profile?.account_status !== 'active') return NextResponse.json({ error: { code: 'FORBIDDEN', message: 'Tu cuenta no tiene acceso al reporte.', requestId } }, { status: 403, headers: privateHeaders });
    if (assurance.data?.currentLevel !== 'aal2') return NextResponse.json({ error: { code: 'MFA_REQUIRED', message: 'Completa la verificación en dos pasos.', requestId } }, { status: 403, headers: privateHeaders });
    const snapshot = await buildReportSnapshot(supabase, user.id, parsed.data);
    const format = url.searchParams.get('format');
    if (format === 'xlsx' || format === 'pdf') {
      const file = await exportReport(snapshot, format);
      return new Response(file.bytes as unknown as BodyInit, {
        status: 200,
        headers: { ...privateHeaders, 'Content-Type': file.contentType, 'Content-Disposition': `attachment; filename="breicorp-reporte-${parsed.data.from}-${parsed.data.to}.${file.extension}"`, 'X-Content-Type-Options': 'nosniff' },
      });
    }
    if (format) return NextResponse.json({ error: { code: 'INVALID_FORMAT', message: 'Formato de exportación no disponible.', requestId } }, { status: 422, headers: privateHeaders });
    return NextResponse.json({ data: snapshot }, { status: 200, headers: privateHeaders });
  } catch (error) {
    const forbidden = error instanceof Error && error.message === 'REPORT_FORBIDDEN';
    return NextResponse.json({ error: { code: forbidden ? 'FORBIDDEN' : 'REPORT_UNAVAILABLE', message: forbidden ? 'No tienes permisos para consultar reportes.' : 'No se pudo generar el reporte.', requestId } }, { status: forbidden ? 403 : 500, headers: privateHeaders });
  }
}
