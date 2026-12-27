'use server';

import { redirect } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

const uuid = z.uuid();
const money = z.string().regex(/^\d{1,16}(\.\d{1,2})?$/);
const date = z.iso.date();

async function clientOrRedirect() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  return supabase;
}

export async function createSaasPlan(formData: FormData) {
  const rawFeatures = formData.get('features');
  let features: unknown = {};
  try { features = JSON.parse(String(rawFeatures || '{}')); } catch { redirect('/saas?error=datos'); }
  const parsed = z.object({
    id: uuid, company: uuid, code: z.string().trim().toUpperCase().regex(/^[A-Z0-9_-]{2,40}$/),
    name: z.string().trim().min(2).max(120), description: z.string().trim().max(2000),
    currency: z.string().regex(/^[A-Z]{3}$/), period: z.enum(['monthly', 'quarterly', 'yearly']),
    amount: money, features: z.record(z.string(), z.unknown()),
  }).safeParse({
    id: formData.get('id'), company: formData.get('company_id'), code: formData.get('plan_code'),
    name: formData.get('name'), description: formData.get('description') || '', currency: formData.get('currency'),
    period: formData.get('billing_period'), amount: formData.get('amount'), features,
  });
  if (!parsed.success) redirect('/saas?error=datos');
  const supabase = await clientOrRedirect();
  const { id, company, code, name, description, currency, period, amount } = parsed.data;
  const { error } = await supabase.rpc('create_saas_plan', {
    p_id: id, p_company: company, p_code: code, p_name: name, p_description: description,
    p_currency: currency, p_period: period, p_amount: amount, p_features: features,
  });
  if (error) redirect('/saas?error=plan');
  redirect('/saas?empresa=' + company + '&plan=creado');
}

export async function activateSaasPlan(formData: FormData) {
  const plan = uuid.safeParse(formData.get('plan_id'));
  if (!plan.success) redirect('/saas?error=datos');
  const supabase = await clientOrRedirect();
  const { error } = await supabase.rpc('activate_saas_plan', { p_plan: plan.data });
  if (error) redirect('/saas?error=activacion');
  redirect('/saas?plan=activado');
}

export async function createSaasSubscription(formData: FormData) {
  const parsed = z.object({ id: uuid, company: uuid, contract: uuid, plan: uuid, responsible: uuid, starts: date, ends: date, due: date, amount: money }).safeParse({
    id: formData.get('id'), company: formData.get('company_id'), contract: formData.get('contract_id'), plan: formData.get('plan_id'),
    responsible: formData.get('responsible_id'), starts: formData.get('starts_on'), ends: formData.get('ends_on'), due: formData.get('payment_due_on'), amount: formData.get('amount'),
  });
  if (!parsed.success) redirect('/saas?error=datos');
  const supabase = await clientOrRedirect();
  const { id, company, contract, plan, responsible, starts, ends, due, amount } = parsed.data;
  const { error } = await supabase.rpc('create_saas_subscription', { p_id: id, p_company: company, p_contract: contract, p_plan: plan, p_responsible: responsible, p_starts: starts, p_ends: ends, p_due: due, p_amount: amount });
  if (error) redirect('/saas?error=suscripcion');
  redirect('/saas?empresa=' + company + '&suscripcion=creada');
}

export async function renewSaasSubscription(formData: FormData) {
  const parsed = z.object({ subscription: uuid, plan: uuid, starts: date, ends: date, due: date, amount: money }).safeParse({
    subscription: formData.get('subscription_id'), plan: formData.get('plan_id'), starts: formData.get('starts_on'), ends: formData.get('ends_on'), due: formData.get('payment_due_on'), amount: formData.get('amount'),
  });
  if (!parsed.success) redirect('/saas?error=datos');
  const supabase = await clientOrRedirect();
  const { error } = await supabase.rpc('renew_saas_subscription', { p_id: parsed.data.subscription, p_plan: parsed.data.plan, p_starts: parsed.data.starts, p_ends: parsed.data.ends, p_due: parsed.data.due, p_amount: parsed.data.amount });
  if (error) redirect('/saas?error=renovacion');
  redirect('/saas?renovacion=registrada');
}

export async function setSaasSubscriptionStatus(formData: FormData) {
  const parsed = z.object({ subscription: uuid, status: z.enum(['active', 'suspended', 'expired', 'cancelled']), reason: z.string().trim().min(3).max(500) }).safeParse({ subscription: formData.get('subscription_id'), status: formData.get('status'), reason: formData.get('reason') });
  if (!parsed.success) redirect('/saas?error=datos');
  const supabase = await clientOrRedirect();
  const { error } = await supabase.rpc('set_saas_subscription_status', { p_subscription: parsed.data.subscription, p_status: parsed.data.status, p_note: parsed.data.reason });
  if (error) redirect('/saas?error=estado');
  redirect('/saas?estado=actualizado');
}

export async function recordSaasPayment(formData: FormData) {
  const parsed = z.object({ id: uuid, key: uuid, subscription: uuid, term: uuid, account: uuid, category: uuid, amount: money, reference: z.string().trim().min(2).max(180), paidOn: date }).safeParse({
    id: formData.get('id'), key: formData.get('idempotency_key'), subscription: formData.get('subscription_id'), term: formData.get('term_id'),
    account: formData.get('account_id'), category: formData.get('category_id'), amount: formData.get('amount'), reference: formData.get('reference'), paidOn: formData.get('paid_on'),
  });
  if (!parsed.success) redirect('/saas?error=datos');
  const supabase = await clientOrRedirect();
  const { error } = await supabase.rpc('record_saas_payment', { p_id: parsed.data.id, p_key: parsed.data.key, p_subscription: parsed.data.subscription, p_term: parsed.data.term, p_account: parsed.data.account, p_category: parsed.data.category, p_amount: parsed.data.amount, p_reference: parsed.data.reference, p_paid_at: `${parsed.data.paidOn}T12:00:00-05:00` });
  if (error) redirect('/saas?error=pago');
  redirect('/saas?pago=registrado');
}

export async function createSaasTicket(formData: FormData) {
  const dueAt = formData.get('due_at');
  const parsed = z.object({ id: uuid, subscription: uuid, title: z.string().trim().min(4).max(180), description: z.string().trim().min(10).max(4000), channel: z.enum(['email', 'phone', 'whatsapp', 'in_person', 'other']), category: z.string().trim().min(2).max(80), priority: z.enum(['low', 'normal', 'high', 'urgent']), assigned: uuid, dueAt: z.string().regex(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/).nullable() }).safeParse({
    id: formData.get('id'), subscription: formData.get('subscription_id'), title: formData.get('title'), description: formData.get('description'), channel: formData.get('channel'), category: formData.get('category'), priority: formData.get('priority'), assigned: formData.get('assigned_to'), dueAt: dueAt ? String(dueAt) : null,
  });
  if (!parsed.success) redirect('/saas?error=datos');
  const supabase = await clientOrRedirect();
  const d = parsed.data;
  const { error } = await supabase.rpc('create_saas_ticket', { p_id: d.id, p_subscription: d.subscription, p_title: d.title, p_description: d.description, p_channel: d.channel, p_category: d.category, p_priority: d.priority, p_assigned: d.assigned, p_due_at: d.dueAt ? `${d.dueAt}:00-05:00` : null });
  if (error) redirect('/saas?error=soporte');
  redirect('/saas?ticket=creado');
}

export async function updateSaasTicket(formData: FormData) {
  const assignedValue = formData.get('assigned_to');
  const parsed = z.object({ ticket: uuid, status: z.enum(['open', 'in_progress', 'waiting_customer', 'resolved', 'closed']), assigned: uuid.nullable(), note: z.string().trim().max(2000) }).safeParse({ ticket: formData.get('ticket_id'), status: formData.get('status'), assigned: assignedValue ? String(assignedValue) : null, note: formData.get('note') || '' });
  if (!parsed.success) redirect('/saas?error=datos');
  const supabase = await clientOrRedirect();
  const { error } = await supabase.rpc('update_saas_ticket', { p_ticket: parsed.data.ticket, p_status: parsed.data.status, p_assigned: parsed.data.assigned, p_note: parsed.data.note });
  if (error) redirect('/saas?error=actualizacion');
  redirect('/saas?ticket=actualizado');
}
