'use server';

import { redirect } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

async function client() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  return supabase;
}

export async function saveTaxRule(form: FormData) {
  const parsed = z.object({
    taxpayer: z.uuid(), regime: z.uuid(), code: z.string().trim().regex(/^[a-z][a-z0-9_.-]{1,79}$/),
    name: z.string().trim().min(2).max(160), starts: z.iso.date(), ends: z.iso.date().optional(),
    source: z.string().trim().min(3).max(240), parameters: z.string().max(4000), required: z.string().max(1000),
  }).safeParse({ taxpayer: form.get('taxpayer_id'), regime: form.get('regime_id'), code: form.get('rule_code'), name: form.get('rule_name'),
    starts: form.get('valid_from'), ends: form.get('valid_until') || undefined, source: form.get('source_reference'),
    parameters: form.get('parameters'), required: form.get('required_parameters') });
  const back = parsed.success ? `/contabilidad/tributario?taxpayer=${parsed.data.taxpayer}` : '/contabilidad/tributario?error=datos';
  if (!parsed.success || (parsed.data.ends && parsed.data.ends < parsed.data.starts)) redirect(back + (parsed.success ? '&error=datos' : ''));
  let parameters: unknown;
  try { parameters = JSON.parse(parsed.data.parameters); } catch { redirect(back + '&error=datos'); }
  if (!parameters || typeof parameters !== 'object' || Array.isArray(parameters)) redirect(back + '&error=datos');
  const supabase = await client();
  const { error } = await supabase.rpc('save_accounting_tax_rule_in_regime', { p_taxpayer: parsed.data.taxpayer, p_regime: parsed.data.regime, p_code: parsed.data.code,
    p_name: parsed.data.name, p_from: parsed.data.starts, p_until: parsed.data.ends ?? null,
    p_source: parsed.data.source, p_parameters: parameters, p_required: parsed.data.required.split(',').map((v) => v.trim()).filter(Boolean) });
  if (error) redirect(back + '&error=' + (error.code === '42501' ? 'permiso' : 'regla'));
  redirect(back + '&guardado=1');
}

export async function approveTaxRule(form: FormData) {
  const parsed = z.object({ taxpayer: z.uuid(), id: z.uuid() }).safeParse({ taxpayer: form.get('taxpayer_id'), id: form.get('rule_id') });
  if (!parsed.success) redirect('/contabilidad/tributario?error=datos');
  const supabase = await client();
  const { error } = await supabase.rpc('approve_accounting_tax_rule', { p_rule: parsed.data.id });
  const base = `/contabilidad/tributario?taxpayer=${parsed.data.taxpayer}`;
  if (error) redirect(base + '&error=' + (error.code === '42501' ? 'permiso' : 'regla'));
  redirect(base + '&aprobada=1');
}

export async function recordTaxFiling(form: FormData) {
  const parsed = z.object({ taxpayer: z.uuid(), period: z.uuid(), code: z.string().trim().min(2).max(80), evidence: z.string().trim().min(3).max(240), filedAt: z.iso.datetime({ local: true }), payment: z.string().trim().max(120).optional(), paidAt: z.iso.datetime({ local: true }).optional() })
    .safeParse({ taxpayer: form.get('taxpayer_id'), period: form.get('period_id'), code: form.get('filing_code'), evidence: form.get('evidence_reference'), filedAt: form.get('filed_at'), payment: form.get('payment_reference') || undefined, paidAt: form.get('paid_at') || undefined });
  if (!parsed.success || (parsed.data.paidAt && !parsed.data.payment)) redirect('/contabilidad/tributario?error=datos');
  const supabase = await client();
  const { error } = await supabase.rpc('record_accounting_tax_filing', { p_taxpayer: parsed.data.taxpayer, p_period: parsed.data.period,
    p_code: parsed.data.code, p_evidence: parsed.data.evidence, p_filed_at: parsed.data.filedAt,
    p_payment_reference: parsed.data.payment ?? null, p_paid_at: parsed.data.paidAt ?? null });
  const base = `/contabilidad/tributario?taxpayer=${parsed.data.taxpayer}`;
  if (error) redirect(base + '&error=' + (error.code === '42501' ? 'permiso' : 'constancia'));
  redirect(base + '&constancia=1');
}

export async function prepareTaxWorkpaper(form: FormData) {
  const parsed = z.object({ taxpayer: z.uuid(), period: z.uuid(), regime: z.uuid(), code: z.string().trim().regex(/^[a-z][a-z0-9_.-]{1,79}$/), base: z.string().regex(/^\d{1,16}(\.\d{1,2})?$/) })
    .safeParse({ taxpayer: form.get('taxpayer_id'), period: form.get('period_id'), regime: form.get('regime_id'), code: form.get('rule_code'), base: form.get('base_amount') });
  if (!parsed.success) redirect('/contabilidad/tributario?error=datos');
  const supabase = await client();
  const { error } = await supabase.rpc('prepare_accounting_tax_workpaper_for_regime', { p_taxpayer: parsed.data.taxpayer, p_period: parsed.data.period, p_regime: parsed.data.regime, p_rule_code: parsed.data.code, p_base: parsed.data.base });
  const base = `/contabilidad/tributario?taxpayer=${parsed.data.taxpayer}`;
  if (error) redirect(base + '&error=' + (error.code === '42501' ? 'permiso' : 'calculo'));
  redirect(base + '&papel=1');
}

export async function prepareTaxBook(form: FormData) {
  const parsed = z.object({ taxpayer: z.uuid(), period: z.uuid(), format: z.uuid() }).safeParse({
    taxpayer: form.get('taxpayer_id'), period: form.get('period_id'), format: form.get('format_id'),
  });
  if (!parsed.success) redirect('/contabilidad/tributario?error=datos');
  const supabase = await client();
  const { data, error } = await supabase.rpc('prepare_accounting_tax_book', {
    p_taxpayer: parsed.data.taxpayer, p_period: parsed.data.period, p_format: parsed.data.format,
  });
  const base = `/contabilidad/tributario?taxpayer=${parsed.data.taxpayer}`;
  if (error || !data) redirect(base + '&error=' + (error?.code === '42501' ? 'permiso' : 'libro'));
  redirect(base + '&libro=' + data);
}

export async function createTaxRegime(form: FormData) {
  const x = z.object({ taxpayer: z.uuid(), code: z.enum(['NRUS','RER','RMT','RG','OTHER']), name: z.string().trim().min(2).max(120), from: z.iso.date(), until: z.iso.date().optional(), source: z.string().trim().min(3).max(240) }).safeParse({ taxpayer: form.get('taxpayer_id'), code: form.get('regime_code'), name: form.get('regime_name'), from: form.get('valid_from'), until: form.get('valid_until') || undefined, source: form.get('source_reference') });
  if (!x.success || (x.data.until && x.data.until < x.data.from)) redirect('/contabilidad/tributario?error=datos');
  const supabase = await client(); const { error } = await supabase.rpc('create_accounting_tax_regime', { p_taxpayer:x.data.taxpayer,p_code:x.data.code,p_name:x.data.name,p_from:x.data.from,p_until:x.data.until ?? null,p_source:x.data.source });
  const base=`/contabilidad/tributario?taxpayer=${x.data.taxpayer}`; if(error) redirect(base+'&error='+(error.code==='42501'?'permiso':'regimen')); redirect(base+'&regimen=1');
}

export async function approveTaxRegime(form: FormData) {
  const x=z.object({taxpayer:z.uuid(),id:z.uuid()}).safeParse({taxpayer:form.get('taxpayer_id'),id:form.get('regime_id')}); if(!x.success) redirect('/contabilidad/tributario?error=datos');
  const supabase=await client(); const {error}=await supabase.rpc('approve_accounting_tax_regime',{p_regime:x.data.id}); const base=`/contabilidad/tributario?taxpayer=${x.data.taxpayer}`; if(error) redirect(base+'&error=permiso'); redirect(base+'&regimen_aprobado=1');
}

export async function createTaxBookFormat(form: FormData) {
  const x=z.object({taxpayer:z.uuid(),code:z.string().trim().min(2).max(60),version:z.string().trim().min(1).max(40),source:z.string().trim().min(3).max(240),columns:z.string().max(1000)}).safeParse({taxpayer:form.get('taxpayer_id'),code:form.get('book_code'),version:form.get('version'),source:form.get('source_reference'),columns:form.get('columns')});
  if(!x.success) redirect('/contabilidad/tributario?error=datos'); let columns:unknown; try{columns=JSON.parse(x.data.columns)}catch{redirect(`/contabilidad/tributario?taxpayer=${x.data.taxpayer}&error=datos`)}
  if(!Array.isArray(columns) || columns.some((column) => typeof column !== 'string')) redirect(`/contabilidad/tributario?taxpayer=${x.data.taxpayer}&error=datos`);
  const base=`/contabilidad/tributario?taxpayer=${x.data.taxpayer}`; const supabase=await client(); const {error}=await supabase.rpc('create_accounting_tax_book_format',{p_code:x.data.code,p_version:x.data.version,p_source:x.data.source,p_definition:{columns}}); if(error) redirect(base+'&error=formato'); redirect(base+'&formato=1');
}

export async function approveTaxBookFormat(form: FormData) {
  const x=z.object({taxpayer:z.uuid(),id:z.uuid()}).safeParse({taxpayer:form.get('taxpayer_id'),id:form.get('format_id')}); if(!x.success) redirect('/contabilidad/tributario?error=datos');
  const base=`/contabilidad/tributario?taxpayer=${x.data.taxpayer}`; const supabase=await client(); const {error}=await supabase.rpc('approve_accounting_tax_book_format',{p_format:x.data.id}); if(error) redirect(base+'&error=formato'); redirect(base+'&formato_aprobado=1');
}
