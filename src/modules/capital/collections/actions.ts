'use server';

import { redirect } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

const route = '/capital/cobranzas';
const amount = z.string().regex(/^\d{1,14}(\.\d{1,2})?$/);
const id = z.uuid();

async function manager() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const [{ data: capital }, { data: finance }, assurance] = await Promise.all([
    supabase.rpc('has_permission', { required_permission: 'capital.manage' }),
    supabase.rpc('has_permission', { required_permission: 'finance.write' }),
    supabase.auth.mfa.getAuthenticatorAssuranceLevel(),
  ]);
  if (!capital || !finance || assurance.data?.currentLevel !== 'aal2') redirect(`${route}?error=permiso`);
  return supabase;
}

export async function recordLoanCashEvent(form: FormData) {
  const input = z.object({
    contract: id, schedule: id, eventType: z.enum(['borrower_collection', 'investor_interest_settlement', 'investor_principal_settlement', 'interest_advance', 'principal_advance']),
    account: id, category: id, person: id.optional(), interest: amount, principal: amount, value: amount,
    reference: z.string().trim().min(3).max(240), date: z.iso.date(),
  }).safeParse({
    contract: form.get('contract_id'), schedule: form.get('schedule_id'), eventType: form.get('event_type'),
    account: form.get('account_id'), category: form.get('category_id'), person: form.get('person_id') || undefined,
    interest: form.get('interest_amount') || '0', principal: form.get('principal_amount') || '0', value: form.get('amount') || '0',
    reference: form.get('reference'), date: form.get('occurred_on'),
  });
  if (!input.success) redirect(`${route}?error=datos`);
  const { data, error } = await (await manager()).rpc('record_loan_cash_event', {
    p_id: crypto.randomUUID(), p_contract: input.data.contract, p_schedule: input.data.schedule, p_event_type: input.data.eventType,
    p_account: input.data.account, p_category: input.data.category, p_person: input.data.person ?? null,
    p_interest: input.data.eventType === 'borrower_collection' ? input.data.interest : null,
    p_principal: input.data.eventType === 'borrower_collection' ? input.data.principal : null,
    p_amount: input.data.eventType === 'borrower_collection' ? null : input.data.value,
    p_reference: input.data.reference, p_occurred_at: `${input.data.date}T12:00:00-05:00`,
  });
  if (error || !data) redirect(`${route}?error=registro`);
  redirect(`${route}?contrato=${input.data.contract}&registrado=1`);
}

export async function requestPrincipalCoverage(form: FormData) {
  const input = z.object({ contract: id, schedule: id, amount, reference: z.string().trim().min(3).max(240) }).safeParse({
    contract: form.get('contract_id'), schedule: form.get('schedule_id'), amount: form.get('maximum_amount'), reference: form.get('agreement_reference'),
  });
  if (!input.success || Number(input.data.amount) <= 0) redirect(`${route}?error=datos`);
  const { data, error } = await (await manager()).rpc('request_loan_principal_coverage', {
    p_id: crypto.randomUUID(), p_contract: input.data.contract, p_schedule: input.data.schedule, p_maximum: input.data.amount, p_reference: input.data.reference,
  });
  if (error || !data) redirect(`${route}?error=cobertura`);
  redirect(`${route}?contrato=${input.data.contract}&cobertura=solicitada`);
}

export async function reviewPrincipalCoverage(form: FormData) {
  const input = z.object({ coverage: id, status: z.enum(['approved', 'observed']), note: z.string().trim().max(1000).optional() }).safeParse({
    coverage: form.get('coverage_id'), status: form.get('status'), note: form.get('review_note') || undefined,
  });
  if (!input.success) redirect(`${route}?error=datos`);
  const { error } = await (await manager()).rpc('review_loan_principal_coverage', { p_coverage: input.data.coverage, p_status: input.data.status, p_note: input.data.note ?? null });
  if (error) redirect(`${route}?error=revision`);
  redirect(`${route}?cobertura=revisada`);
}

export async function reverseLoanCashEvent(form: FormData) {
  const input = z.object({ event: id, reason: z.string().trim().min(3).max(240) }).safeParse({ event: form.get('event_id'), reason: form.get('reason') });
  if (!input.success) redirect(`${route}?error=datos`);
  const { error } = await (await manager()).rpc('reverse_loan_cash_event', { p_reversal_id: crypto.randomUUID(), p_event: input.data.event, p_reason: input.data.reason });
  if (error) redirect(`${route}?error=reverso`);
  redirect(`${route}?reversado=1`);
}

export async function requestLoanScheduleExtension(form: FormData) {
  const input = z.object({ schedule: id, dueDate: z.iso.date(), reference: z.string().trim().min(3).max(240) }).safeParse({
    schedule: form.get('schedule_id'), dueDate: form.get('requested_due_date'), reference: form.get('agreement_reference'),
  });
  if (!input.success) redirect(`${route}?error=datos`);
  const { data, error } = await (await manager()).rpc('request_loan_schedule_extension', {
    p_id: crypto.randomUUID(), p_schedule: input.data.schedule, p_due_date: input.data.dueDate, p_reference: input.data.reference,
  });
  if (error || !data) redirect(`${route}?error=extension`);
  redirect(`${route}?extension=solicitada`);
}

export async function reviewLoanScheduleExtension(form: FormData) {
  const input = z.object({ extension: id, status: z.enum(['approved', 'observed']), note: z.string().trim().max(1000).optional() }).safeParse({
    extension: form.get('extension_id'), status: form.get('status'), note: form.get('review_note') || undefined,
  });
  if (!input.success) redirect(`${route}?error=datos`);
  const { error } = await (await manager()).rpc('review_loan_schedule_extension', { p_extension: input.data.extension, p_status: input.data.status, p_note: input.data.note ?? null });
  if (error) redirect(`${route}?error=revision`);
  redirect(`${route}?extension=revisada`);
}
