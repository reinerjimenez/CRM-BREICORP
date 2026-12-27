'use server';
import { redirect } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

const movementSchema = z.object({
  key: z.string().uuid(), companyId: z.string().uuid(), accountId: z.string().uuid(),
  type: z.enum(['income', 'expense', 'transfer']),
  amount: z.string().regex(/^\d{1,16}(\.\d{1,2})?$/),
  categoryId: z.string().uuid().optional(), destinationAccountId: z.string().uuid().optional(),
  reference: z.string().trim().max(120).optional(),
});

export async function recordMovement(formData: FormData) {
  const type = formData.get('operation_type');
  const parsed = movementSchema.safeParse({
    key: formData.get('idempotency_key'), companyId: formData.get('company_id'), accountId: formData.get('account_id'), type,
    amount: formData.get('amount'), categoryId: formData.get('category_id') || undefined,
    destinationAccountId: formData.get('destination_account_id') || undefined, reference: formData.get('reference') || undefined,
  });
  if (!parsed.success || (type === 'transfer' ? !parsed.data.destinationAccountId || parsed.data.categoryId : !parsed.data.categoryId || parsed.data.destinationAccountId)) redirect('/finanzas?error=datos');
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { error } = await supabase.rpc('record_finance_operation', {
    p_idempotency_key: parsed.data.key, p_company_id: parsed.data.companyId, p_account_id: parsed.data.accountId,
    p_operation_type: parsed.data.type, p_amount: parsed.data.amount, p_category_id: parsed.data.categoryId ?? null,
    p_destination_account_id: parsed.data.destinationAccountId ?? null, p_external_reference: parsed.data.reference ?? null,
  });
  if (error?.code === '42501') redirect('/finanzas?error=permiso');
  if (error?.code === '22003') redirect('/finanzas?error=saldo');
  if (error?.code === '23505') redirect('/finanzas?error=conflicto');
  if (error) redirect('/finanzas?error=fallo');
  redirect('/finanzas?registrado=1');
}

export async function createObligation(formData: FormData) {
  const parsed = z.object({
    id: z.uuid(),
    company: z.uuid(),
    type: z.enum(['receivable', 'payable']),
    description: z.string().trim().min(2).max(180),
    counterparty: z.string().trim().min(2).max(180),
    amount: z.string().regex(/^\d{1,16}(\.\d{1,2})?$/),
    dueDate: z.iso.date().nullable(),
  }).safeParse({
    id: formData.get('id'), company: formData.get('company_id'),
    type: formData.get('type'), description: formData.get('description'),
    counterparty: formData.get('counterparty'), amount: formData.get('amount'),
    dueDate: formData.get('due_date') || null,
  });
  if (!parsed.success) redirect('/finanzas/obligaciones?error=datos');
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { id, company, type, description, counterparty, amount, dueDate } = parsed.data;
  const { error } = await supabase.rpc('create_finance_obligation', {
    p_id: id, p_company_id: company, p_type: type, p_description: description,
    p_counterparty: counterparty, p_amount: amount, p_due_date: dueDate,
  });
  if (error) redirect('/finanzas/obligaciones?error=registro');
  redirect('/finanzas/obligaciones?registrado=1');
}

export async function assignObligationPayment(formData: FormData) {
  const parsed = z.object({
    obligation: z.uuid(), operation: z.uuid(),
    amount: z.string().regex(/^\d{1,16}(\.\d{1,2})?$/),
  }).safeParse({
    obligation: formData.get('obligation_id'), operation: formData.get('operation_id'),
    amount: formData.get('amount'),
  });
  if (!parsed.success) redirect('/finanzas/obligaciones?error=datos');
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { error } = await supabase.rpc('allocate_obligation', {
    p_obligation_id: parsed.data.obligation, p_operation_id: parsed.data.operation,
    p_amount: parsed.data.amount,
  });
  if (error) redirect('/finanzas/obligaciones?error=asignacion');
  redirect('/finanzas/obligaciones?registrado=1');
}

export async function saveTreasuryControl(form: FormData) {
  const parsed = z.object({
    id: z.uuid(), account: z.uuid(), kind: z.enum(['opening', 'reconciliation', 'reversal']),
    operation: z.uuid().nullable(), amount: z.string().regex(/^\d{1,16}(\.\d{1,2})?$/).nullable(),
    reference: z.string().trim().min(2).max(180),
  }).safeParse({
    id: form.get('id'), account: form.get('account'), kind: form.get('kind'),
    operation: form.get('operation') || null, amount: form.get('amount') || null,
    reference: form.get('reference'),
  });
  if (!parsed.success) redirect('/finanzas/controles?error=datos');
  const { id, account, kind, operation, amount, reference } = parsed.data;
  const supabase = await createClient();
  const { error } = await supabase.rpc('apply_finance_control', {
    p_id: id, p_account: account, p_kind: kind, p_operation: operation,
    p_amount: amount, p_reference: reference,
  });
  if (error) redirect('/finanzas/controles?error=control');
  redirect('/finanzas/controles?registrado=1');
}

export async function requestTreasuryAccount(form: FormData) {
  const parsed = z.object({
    id: z.uuid(), company: z.uuid(), name: z.string().trim().min(2).max(120),
    type: z.enum(['cash', 'bank']), fund: z.enum(['own', 'third_party', 'advance']),
  }).safeParse(Object.fromEntries(form));
  if (!parsed.success) redirect('/finanzas/controles?error=datos');
  const { id, company, name, type, fund } = parsed.data;
  const supabase = await createClient();
  const { error } = await supabase.rpc('request_finance_account', {
    p_id: id, p_company: company, p_name: name, p_type: type, p_fund: fund,
  });
  if (error) redirect('/finanzas/controles?error=cuenta');
  redirect('/finanzas/controles?registrado=1');
}

export async function matchTreasuryStatement(form: FormData) {
  const parsed = z.object({
    id: z.uuid(), movement: z.uuid(), reference: z.string().trim().min(2).max(180),
    date: z.iso.date(), amount: z.string().regex(/^-?\d{1,16}(\.\d{1,2})?$/),
  }).safeParse(Object.fromEntries(form));
  if (!parsed.success) redirect('/finanzas/controles?error=datos');
  const { id, movement, reference, date, amount } = parsed.data;
  const supabase = await createClient();
  const { error } = await supabase.rpc('match_finance_statement', {
    p_id: id, p_movement: movement, p_ref: reference, p_date: date, p_amount: amount,
  });
  if (error) redirect('/finanzas/controles?error=conciliacion');
  redirect('/finanzas/controles?registrado=1');
}

export async function issueAdvance(form: FormData) {
  const parsed = z.object({
    id: z.uuid(), key: z.uuid(), company: z.uuid(), account: z.uuid(), category: z.uuid(),
    amount: z.string().regex(/^\d{1,16}(\.\d{1,2})?$/),
    counterparty: z.string().trim().min(2).max(180),
    reference: z.string().trim().min(2).max(120),
    dueDate: z.iso.date().nullable(),
  }).safeParse({
    id: form.get('id'), key: form.get('key'), company: form.get('company'),
    account: form.get('account'), category: form.get('category'), amount: form.get('amount'),
    counterparty: form.get('counterparty'), reference: form.get('reference'),
    dueDate: form.get('due_date') || null,
  });
  if (!parsed.success) redirect('/finanzas/controles?error=datos');
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { id, key, company, account, category, amount, counterparty, reference, dueDate } = parsed.data;
  const { error } = await supabase.rpc('register_finance_advance', {
    p_id: id, p_key: key, p_company: company, p_account: account, p_category: category,
    p_amount: amount, p_counterparty: counterparty, p_reference: reference, p_due_date: dueDate,
  });
  if (error) redirect('/finanzas/controles?error=anticipo');
  redirect('/finanzas/controles?registrado=1');
}
