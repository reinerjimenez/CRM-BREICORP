'use server';

import { redirect } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

const internalRoute = '/capital/oportunidades';
const uuid = z.uuid();
const amount = z.string().regex(/^\d{1,14}(\.\d{1,2})?$/);

async function manager() {
  const supabase = await createClient();
  const [{ data: { user } }, { data: allowed }, assurance] = await Promise.all([
    supabase.auth.getUser(),
    supabase.rpc('has_permission', { required_permission: 'capital.manage' }),
    supabase.auth.mfa.getAuthenticatorAssuranceLevel(),
  ]);
  if (!user) redirect('/acceso');
  if (!allowed || assurance.data?.currentLevel !== 'aal2') redirect(`${internalRoute}?error=permiso`);
  return supabase;
}

async function callInternal(name: string, args: Record<string, unknown>, query = '') {
  const supabase = await manager();
  const { error } = await supabase.rpc(name, args);
  if (error) redirect(`${internalRoute}?error=${query || 'operacion'}`);
  redirect(`${internalRoute}?ok=${query || '1'}`);
}

export async function createCapitalOpportunity(form: FormData) {
  const parsed = z.object({ id: uuid, company: uuid, reference: z.string().trim().min(3).max(100), assignee: uuid }).safeParse({ id: form.get('id'), company: form.get('company_id'), reference: form.get('internal_reference'), assignee: form.get('assigned_to') });
  if (!parsed.success) redirect(`${internalRoute}?error=datos`);
  await callInternal('create_capital_opportunity', { p_id: parsed.data.id, p_company: parsed.data.company, p_reference: parsed.data.reference, p_assignee: parsed.data.assignee }, 'creada');
}

export async function createCapitalOpportunityVersion(form: FormData) {
  const parsed = z.object({ opportunity: uuid, title: z.string().trim().min(5).max(140), summary: z.string().trim().min(40).max(2000), region: z.string().trim().min(2).max(120), target: amount, currency: z.enum(['PEN', 'USD']), minimum: amount, disclosure: z.string().trim().min(40).max(4000) }).safeParse({ opportunity: form.get('opportunity_id'), title: form.get('public_title'), summary: form.get('public_summary'), region: form.get('public_region'), target: form.get('target_amount'), currency: form.get('currency'), minimum: form.get('minimum_participation'), disclosure: form.get('disclosure') });
  if (!parsed.success || Number(parsed.data.target) <= 0 || Number(parsed.data.minimum) <= 0 || Number(parsed.data.minimum) > Number(parsed.data.target)) redirect(`${internalRoute}?error=datos`);
  await callInternal('create_capital_opportunity_version', { p_opportunity: parsed.data.opportunity, p_public_title: parsed.data.title, p_public_summary: parsed.data.summary, p_region: parsed.data.region, p_target: parsed.data.target, p_currency: parsed.data.currency, p_minimum: parsed.data.minimum, p_disclosure: parsed.data.disclosure }, 'version');
}

export async function submitCapitalOpportunityVersion(form: FormData) {
  const parsed = uuid.safeParse(form.get('version_id')); if (!parsed.success) redirect(`${internalRoute}?error=datos`);
  await callInternal('submit_capital_opportunity_version', { p_version: parsed.data }, 'revision');
}

export async function reviewCapitalOpportunityVersion(form: FormData) {
  const parsed = z.object({ version: uuid, decision: z.enum(['approved', 'rejected']), note: z.string().trim().max(1000) }).safeParse({ version: form.get('version_id'), decision: form.get('decision'), note: form.get('review_note') ?? '' });
  if (!parsed.success || (parsed.data.decision === 'rejected' && parsed.data.note.length < 3)) redirect(`${internalRoute}?error=datos`);
  await callInternal('review_capital_opportunity_version', { p_version: parsed.data.version, p_decision: parsed.data.decision, p_note: parsed.data.note || null }, 'decision');
}

export async function publishCapitalOpportunity(form: FormData) {
  const parsed = uuid.safeParse(form.get('version_id')); if (!parsed.success) redirect(`${internalRoute}?error=datos`);
  await callInternal('publish_capital_opportunity', { p_version: parsed.data }, 'publicada');
}

export async function setCapitalOpportunityStatus(form: FormData) {
  const parsed = z.object({ opportunity: uuid, status: z.enum(['paused', 'closed', 'retired']), note: z.string().trim().min(5).max(1000) }).safeParse({ opportunity: form.get('opportunity_id'), status: form.get('status'), note: form.get('note') });
  if (!parsed.success) redirect(`${internalRoute}?error=datos`);
  await callInternal('set_capital_opportunity_status', { p_opportunity: parsed.data.opportunity, p_status: parsed.data.status, p_note: parsed.data.note }, 'estado');
}

export async function requestCapitalMarketplaceActivation(form: FormData) {
  const parsed = z.object({ evidence: z.string().trim().min(5).max(240), reason: z.string().trim().min(10).max(1000) }).safeParse({ evidence: form.get('evidence_reference'), reason: form.get('reason') });
  if (!parsed.success) redirect(`${internalRoute}?error=datos`);
  await callInternal('request_capital_marketplace_activation', { p_evidence: parsed.data.evidence, p_reason: parsed.data.reason }, 'activacion_solicitada');
}

export async function reviewCapitalMarketplaceActivation(form: FormData) {
  const parsed = z.object({ approve: z.enum(['yes', 'no']), note: z.string().trim().min(5).max(1000) }).safeParse({ approve: form.get('approve'), note: form.get('note') });
  if (!parsed.success) redirect(`${internalRoute}?error=datos`);
  await callInternal('review_capital_marketplace_activation', { p_approve: parsed.data.approve === 'yes', p_note: parsed.data.note }, 'activacion_revisada');
}

export async function disableCapitalMarketplace(form: FormData) {
  const parsed = z.string().trim().min(5).max(1000).safeParse(form.get('reason'));
  if (!parsed.success) redirect(`${internalRoute}?error=datos`);
  await callInternal('disable_capital_marketplace', { p_reason: parsed.data }, 'catalogo_deshabilitado');
}

export async function recordCapitalOpportunityInterest(form: FormData) {
  const parsed = z.object({ version: uuid, amount, currency: z.enum(['PEN', 'USD']) }).safeParse({ version: form.get('version_id'), amount: form.get('amount'), currency: form.get('currency') });
  if (!parsed.success || Number(parsed.data.amount) <= 0) redirect('/portal/capital/oportunidades?error=datos');
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { error } = await supabase.rpc('create_capital_opportunity_interest', { p_version: parsed.data.version, p_amount: parsed.data.amount, p_currency: parsed.data.currency });
  if (error) redirect(`/portal/capital/oportunidades?error=${error.code === '23505' ? 'interes_existente' : 'no_disponible'}`);
  redirect('/portal/capital/oportunidades?interes=registrado');
}

export async function createCapitalOpportunityAllocation(form: FormData) {
  const parsed = z.object({ id: uuid, version: uuid, person: uuid, amount, currency: z.enum(['PEN', 'USD']), key: uuid }).safeParse({ id: form.get('id'), version: form.get('version_id'), person: form.get('person_id'), amount: form.get('amount'), currency: form.get('currency'), key: form.get('idempotency_key') });
  if (!parsed.success || Number(parsed.data.amount) <= 0) redirect(`${internalRoute}?error=datos`);
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const assurance = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
  if (assurance.data?.currentLevel !== 'aal2') redirect('/seguridad/mfa');
  const { error } = await supabase.rpc('create_capital_opportunity_allocation', { p_id: parsed.data.id, p_version: parsed.data.version, p_person: parsed.data.person, p_amount: parsed.data.amount, p_currency: parsed.data.currency, p_idempotency: parsed.data.key });
  if (error) redirect(`${internalRoute}?error=asignacion`);
  redirect(`${internalRoute}?ok=asignacion`);
}

export async function reviewCapitalOpportunityAllocation(form: FormData) {
  const parsed = z.object({ id: uuid, decision: z.enum(['yes', 'no']), note: z.string().trim().max(1000) }).safeParse({ id: form.get('allocation_id'), decision: form.get('approve'), note: form.get('note') ?? '' });
  if (!parsed.success || (parsed.data.decision === 'no' && parsed.data.note.length < 3)) redirect(`${internalRoute}?error=datos`);
  await callInternal('review_capital_opportunity_allocation', { p_allocation: parsed.data.id, p_approve: parsed.data.decision === 'yes', p_note: parsed.data.note || null }, 'asignacion_revisada');
}
