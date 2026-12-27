'use server';

import { randomUUID } from 'node:crypto';
import { redirect } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

const uuid = z.uuid();
const date = z.iso.date();
const money = z.string().regex(/^\d{1,16}(\.\d{1,2})?$/);

async function run(path: string, rpc: string, args: Record<string, unknown>, failure: string) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { error } = await supabase.rpc(rpc, args);
  if (error) redirect(`${path}?error=${failure}`);
  redirect(`${path}?guardado=1`);
}

export async function createServiceQuote(form: FormData) {
  const path = form.get('service_type') === 'professional' ? '/servicios' : '/proyectos';
  const p = z.object({ company: uuid, type: z.enum(['digital_project', 'professional']), prospect: uuid, title: z.string().trim().min(4).max(180), diagnosis: z.string().max(4000), scope: z.string().trim().min(10).max(8000), mode: z.enum(['single', 'recurring', 'milestone']), scheduleText: z.string().trim().min(2).max(12000), amount: money, currency: z.string().regex(/^[A-Z]{3}$/), starts: date, ends: date, responsible: uuid }).safeParse({ company: form.get('company_id'), type: form.get('service_type'), prospect: form.get('prospect_id'), title: form.get('title'), diagnosis: form.get('diagnosis') || '', scope: form.get('scope'), mode: form.get('billing_mode'), scheduleText: form.get('billing_schedule'), amount: form.get('amount'), currency: form.get('currency'), starts: form.get('starts_on'), ends: form.get('ends_on'), responsible: form.get('responsible_id') });
  if (!p.success) redirect(`${path}?error=datos`);
  const d = p.data;
  const schedule = d.scheduleText.split(/\r?\n/).map((line) => line.trim()).filter(Boolean).map((line) => {
    const [label, due_on, amount, ...extra] = line.split('|').map((value) => value.trim());
    return { label, due_on, amount, extra };
  });
  if (schedule.length < 1 || (d.mode === 'single' && schedule.length !== 1) || schedule.some((item) => item.extra.length || !item.label || item.label.length > 180 || !date.safeParse(item.due_on).success || !money.safeParse(item.amount).success)) redirect(`${path}?error=calendario`);
  const cents = schedule.reduce((sum, item) => sum + Math.round(Number(item.amount) * 100), 0);
  if (cents !== Math.round(Number(d.amount) * 100)) redirect(`${path}?error=calendario`);
  await run(path, 'create_service_quote', { p_id: randomUUID(), p_company: d.company, p_type: d.type, p_prospect: d.prospect, p_title: d.title, p_diagnosis: d.diagnosis, p_scope: d.scope, p_mode: d.mode, p_schedule: schedule.map(({ label, due_on, amount }) => ({ label, due_on, amount })), p_amount: d.amount, p_currency: d.currency, p_start: d.starts, p_end: d.ends, p_responsible: d.responsible }, 'cotizacion');
}

export async function approveServiceQuote(form: FormData) {
  const p = z.object({ quote: uuid, type: z.enum(['digital_project', 'professional']) }).safeParse({ quote: form.get('quote_id'), type: form.get('service_type') });
  if (!p.success) redirect('/proyectos?error=datos');
  await run(p.data.type === 'professional' ? '/servicios' : '/proyectos', 'approve_service_quote', { p_quote: p.data.quote, p_contract: randomUUID(), p_engagement: randomUUID() }, 'aprobacion');
}

export async function setServiceStatus(form: FormData) {
  const p = z.object({ id: uuid, type: z.enum(['digital_project', 'professional']), status: z.enum(['planned', 'in_progress', 'paused', 'completed', 'cancelled']), note: z.string().trim().min(3).max(500) }).safeParse({ id: form.get('engagement_id'), type: form.get('service_type'), status: form.get('status'), note: form.get('note') });
  if (!p.success) redirect('/proyectos?error=datos');
  await run(p.data.type === 'professional' ? '/servicios' : '/proyectos', 'set_service_engagement_status', { p_engagement: p.data.id, p_status: p.data.status, p_note: p.data.note }, 'estado');
}

export async function createMilestone(form: FormData) {
  const p = z.object({ id: uuid, engagement: uuid, title: z.string().trim().min(3).max(180), description: z.string().max(2000), weight: z.string().regex(/^\d{1,3}(\.\d{1,2})?$/), due: date, type: z.enum(['digital_project', 'professional']) }).safeParse({ id: form.get('id'), engagement: form.get('engagement_id'), title: form.get('title'), description: form.get('description') || '', weight: form.get('weight'), due: form.get('due_on'), type: form.get('service_type') });
  if (!p.success) redirect('/proyectos?error=datos');
  await run(p.data.type === 'professional' ? '/servicios' : '/proyectos', 'create_service_milestone', { p_id: p.data.id, p_engagement: p.data.engagement, p_title: p.data.title, p_description: p.data.description, p_weight: p.data.weight, p_due: p.data.due }, 'hito');
}

export async function updateMilestone(form: FormData) {
  const p = z.object({ id: uuid, type: z.enum(['digital_project', 'professional']), status: z.enum(['pending', 'in_progress', 'review', 'completed', 'blocked']), note: z.string().max(1000) }).safeParse({ id: form.get('milestone_id'), type: form.get('service_type'), status: form.get('status'), note: form.get('note') || '' });
  if (!p.success) redirect('/proyectos?error=datos');
  await run(p.data.type === 'professional' ? '/servicios' : '/proyectos', 'update_service_milestone', { p_milestone: p.data.id, p_status: p.data.status, p_note: p.data.note }, 'hito');
}

export async function createServiceTask(form: FormData) {
  const milestone = form.get('milestone_id');
  const p = z.object({ id: uuid, engagement: uuid, milestone: uuid.nullable(), title: z.string().trim().min(3).max(180), description: z.string().max(2000), assignee: uuid, due: z.string().regex(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/), priority: z.enum(['low', 'normal', 'high', 'urgent']), type: z.enum(['digital_project', 'professional']) }).safeParse({ id: form.get('id'), engagement: form.get('engagement_id'), milestone: milestone ? String(milestone) : null, title: form.get('title'), description: form.get('description') || '', assignee: form.get('assigned_to'), due: form.get('due_at'), priority: form.get('priority'), type: form.get('service_type') });
  if (!p.success) redirect('/proyectos?error=datos');
  await run(p.data.type === 'professional' ? '/servicios' : '/proyectos', 'create_service_task', { p_id: p.data.id, p_engagement: p.data.engagement, p_milestone: p.data.milestone, p_title: p.data.title, p_description: p.data.description, p_assignee: p.data.assignee, p_due: `${p.data.due}:00-05:00`, p_priority: p.data.priority }, 'tarea');
}

export async function updateServiceTask(form: FormData) {
  const p = z.object({ id: uuid, type: z.enum(['digital_project', 'professional']), status: z.enum(['pending', 'in_progress', 'review', 'completed', 'blocked']), note: z.string().max(1000) }).safeParse({ id: form.get('task_id'), type: form.get('service_type'), status: form.get('status'), note: form.get('note') || '' });
  if (!p.success) redirect('/proyectos?error=datos');
  await run(p.data.type === 'professional' ? '/servicios' : '/proyectos', 'update_service_task', { p_task: p.data.id, p_status: p.data.status, p_note: p.data.note }, 'tarea');
}

export async function createDeliverable(form: FormData) {
  const milestone = form.get('milestone_id');
  const p = z.object({ id: uuid, engagement: uuid, milestone: uuid.nullable(), title: z.string().trim().min(3).max(180), description: z.string().max(3000), evidence: z.string().trim().min(2).max(500), type: z.enum(['digital_project', 'professional']) }).safeParse({ id: form.get('id'), engagement: form.get('engagement_id'), milestone: milestone ? String(milestone) : null, title: form.get('title'), description: form.get('description') || '', evidence: form.get('evidence_reference'), type: form.get('service_type') });
  if (!p.success) redirect('/proyectos?error=datos');
  await run(p.data.type === 'professional' ? '/servicios' : '/proyectos', 'create_service_deliverable', { p_id: p.data.id, p_engagement: p.data.engagement, p_milestone: p.data.milestone, p_title: p.data.title, p_description: p.data.description, p_evidence: p.data.evidence }, 'entregable');
}

export async function reviewDeliverable(form: FormData) {
  const p = z.object({ id: uuid, type: z.enum(['digital_project', 'professional']), status: z.enum(['accepted', 'changes_requested']), note: z.string().max(1000) }).safeParse({ id: form.get('deliverable_id'), type: form.get('service_type'), status: form.get('status'), note: form.get('note') || '' });
  if (!p.success) redirect('/proyectos?error=datos');
  await run(p.data.type === 'professional' ? '/servicios' : '/proyectos', 'review_service_deliverable', { p_deliverable: p.data.id, p_status: p.data.status, p_note: p.data.note }, 'revision');
}

export async function requestScopeChange(form: FormData) {
  const p = z.object({ id: uuid, engagement: uuid, type: z.enum(['digital_project', 'professional']), scope: z.string().trim().min(10).max(8000), amount: money, label: z.string().trim().min(2).max(180), due: date, reason: z.string().trim().min(4).max(1000) }).safeParse({ id: form.get('id'), engagement: form.get('engagement_id'), type: form.get('service_type'), scope: form.get('requested_scope'), amount: form.get('amount_delta'), label: form.get('billing_label'), due: form.get('due_date'), reason: form.get('reason') });
  if (!p.success) redirect('/proyectos?error=datos');
  await run(p.data.type === 'professional' ? '/servicios' : '/proyectos', 'request_service_scope_change', { p_id: p.data.id, p_engagement: p.data.engagement, p_scope: p.data.scope, p_amount: p.data.amount, p_label: p.data.label, p_due: p.data.due, p_reason: p.data.reason }, 'alcance');
}

export async function reviewScopeChange(form: FormData) {
  const p = z.object({ id: uuid, type: z.enum(['digital_project', 'professional']), status: z.enum(['approved', 'rejected']), note: z.string().trim().min(3).max(1000) }).safeParse({ id: form.get('change_id'), type: form.get('service_type'), status: form.get('status'), note: form.get('note') });
  if (!p.success) redirect('/proyectos?error=datos');
  await run(p.data.type === 'professional' ? '/servicios' : '/proyectos', 'review_service_scope_change', { p_change: p.data.id, p_status: p.data.status, p_note: p.data.note }, 'alcance');
}

export async function recordServicePayment(form: FormData) {
  const p = z.object({ id: uuid, key: uuid, billing: uuid, account: uuid, category: uuid, amount: money, reference: z.string().trim().min(2).max(180), paid: date, type: z.enum(['digital_project', 'professional']) }).safeParse({ id: form.get('id'), key: form.get('idempotency_key'), billing: form.get('billing_item_id'), account: form.get('account_id'), category: form.get('category_id'), amount: form.get('amount'), reference: form.get('reference'), paid: form.get('paid_on'), type: form.get('service_type') });
  if (!p.success) redirect('/proyectos?error=datos');
  await run(p.data.type === 'professional' ? '/servicios' : '/proyectos', 'record_service_payment', { p_id: p.data.id, p_key: p.data.key, p_billing_item: p.data.billing, p_account: p.data.account, p_category: p.data.category, p_amount: p.data.amount, p_reference: p.data.reference, p_paid_at: `${p.data.paid}T12:00:00-05:00` }, 'pago');
}
