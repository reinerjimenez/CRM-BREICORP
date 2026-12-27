'use server';

import { redirect } from 'next/navigation';
import Decimal from 'decimal.js';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

const operationSchema = z.object({
  taxpayerId: z.uuid(),
  operationId: z.uuid(),
  periodId: z.uuid(),
  idempotencyKey: z.uuid(),
});

const depreciationSchema = z.object({
  taxpayerId: z.uuid(),
  assetId: z.uuid(),
  periodId: z.uuid(),
  idempotencyKey: z.uuid(),
});

async function requireUser() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  return supabase;
}

export async function postFinanceOperation(formData: FormData) {
  const parsed = operationSchema.safeParse({
    taxpayerId: formData.get('taxpayer_id'),
    operationId: formData.get('operation_id'),
    periodId: formData.get('period_id'),
    idempotencyKey: formData.get('idempotency_key'),
  });
  if (!parsed.success) redirect('/contabilidad?error=datos');
  const supabase = await requireUser();
  const { error } = await supabase.rpc('post_finance_operation', {
    p_taxpayer: parsed.data.taxpayerId,
    p_operation: parsed.data.operationId,
    p_period: parsed.data.periodId,
    p_idempotency_key: parsed.data.idempotencyKey,
  });
  if (error?.code === '42501') redirect('/contabilidad?error=permiso');
  if (error) redirect('/contabilidad?error=registro');
  redirect('/contabilidad?registrado=1');
}

export async function prepareAssetDepreciation(formData: FormData) {
  const parsed = depreciationSchema.safeParse({
    taxpayerId: formData.get('taxpayer_id'),
    assetId: formData.get('asset_id'),
    periodId: formData.get('period_id'),
    idempotencyKey: formData.get('idempotency_key'),
  });
  if (!parsed.success) redirect('/contabilidad?error=datos');
  const supabase = await requireUser();
  const { error } = await supabase.rpc('prepare_fixed_asset_depreciation', {
    p_taxpayer: parsed.data.taxpayerId,
    p_asset: parsed.data.assetId,
    p_period: parsed.data.periodId,
    p_idempotency_key: parsed.data.idempotencyKey,
  });
  const scope = `taxpayer=${parsed.data.taxpayerId}&period=${parsed.data.periodId}`;
  if (error?.code === '42501') redirect(`/contabilidad?${scope}&error=permiso`);
  if (error) redirect(`/contabilidad?${scope}&error=calculo`);
  redirect(`/contabilidad?${scope}&borrador=1`);
}

export async function prepareManualAdjustment(formData: FormData) {
  const schema = z.object({
    taxpayerId: z.uuid(), periodId: z.uuid(), debitAccountId: z.uuid(), creditAccountId: z.uuid(),
    idempotencyKey: z.uuid(), entryDate: z.iso.date(), memo: z.string().trim().min(2).max(240),
    amount: z.string().regex(/^\d{1,16}(\.\d{1,2})?$/),
    dimension: z.uuid().optional(),
  }).refine((data) => data.debitAccountId !== data.creditAccountId, { path: ['creditAccountId'] });
  const parsed = schema.safeParse({
    taxpayerId: formData.get('taxpayer_id'), periodId: formData.get('period_id'),
    debitAccountId: formData.get('debit_account_id'), creditAccountId: formData.get('credit_account_id'),
    idempotencyKey: formData.get('idempotency_key'), entryDate: formData.get('entry_date'),
    memo: formData.get('memo'), amount: formData.get('amount'), dimension: formData.get('dimension') || undefined,
  });
  if (!parsed.success) redirect('/contabilidad?error=datos');
  const supabase = await requireUser();
  const { error } = await supabase.rpc('prepare_accounting_journal', {
    p_taxpayer: parsed.data.taxpayerId, p_period: parsed.data.periodId, p_entry_date: parsed.data.entryDate,
    p_memo: parsed.data.memo, p_source_type: 'adjustment', p_source_id: parsed.data.idempotencyKey,
    p_idempotency_key: parsed.data.idempotencyKey,
    p_lines: [
      { account_id: parsed.data.debitAccountId, description: parsed.data.memo, debit: parsed.data.amount, credit: '0',
        ...(parsed.data.dimension ? { dimension_value_id: parsed.data.dimension } : {}) },
      { account_id: parsed.data.creditAccountId, description: parsed.data.memo, debit: '0', credit: parsed.data.amount,
        ...(parsed.data.dimension ? { dimension_value_id: parsed.data.dimension } : {}) },
    ],
  });
  if (error?.code === '42501') redirect('/contabilidad?error=permiso');
  if (error) redirect('/contabilidad?error=asiento');
  redirect('/contabilidad?borrador=1');
}

export async function postAccountingDraft(formData: FormData) {
  const parsed = z.object({ entryId: z.uuid() }).safeParse({ entryId: formData.get('entry_id') });
  if (!parsed.success) redirect('/contabilidad?error=datos');
  const supabase = await requireUser();
  const { error } = await supabase.rpc('post_accounting_draft', { p_entry: parsed.data.entryId });
  if (error?.code === '42501') redirect('/contabilidad?error=permiso');
  if (error) redirect('/contabilidad?error=periodo');
  redirect('/contabilidad?contabilizado=1');
}

export async function reverseAccountingEntry(formData: FormData) {
  const parsed = z.object({
    entryId: z.uuid(), periodId: z.uuid(), idempotencyKey: z.uuid(), entryDate: z.iso.date(),
    reason: z.string().trim().min(3).max(231), taxpayerId: z.uuid().optional(),
  }).safeParse({
    entryId: formData.get('entry_id'), periodId: formData.get('period_id'),
    idempotencyKey: formData.get('idempotency_key'), entryDate: formData.get('entry_date'), reason: formData.get('reason'),
    taxpayerId: formData.get('taxpayer_id') || undefined,
  });
  if (!parsed.success) redirect('/contabilidad?error=datos');
  const supabase = await requireUser();
  const { error } = await supabase.rpc('reverse_accounting_entry', {
    p_entry: parsed.data.entryId, p_period: parsed.data.periodId, p_entry_date: parsed.data.entryDate,
    p_idempotency_key: parsed.data.idempotencyKey, p_reason: parsed.data.reason,
  });
  if (error?.code === '42501') redirect('/contabilidad?error=permiso');
  if (error) redirect('/contabilidad?error=reverso');
  if (parsed.data.taxpayerId) workspaceRedirect({ taxpayer_id: parsed.data.taxpayerId, period_id: parsed.data.periodId }, 'reversado=1');
  redirect('/contabilidad?reversado=1');
}

export async function closeAccountingPeriod(formData: FormData) {
  const parsed = z.object({ taxpayerId: z.uuid(), periodId: z.uuid(), reason: z.string().trim().min(3).max(240) })
    .safeParse({ taxpayerId: formData.get('taxpayer_id'), periodId: formData.get('period_id'), reason: formData.get('reason') });
  if (!parsed.success) redirect('/contabilidad?error=datos');
  const supabase = await requireUser();
  const { error } = await supabase.rpc('close_accounting_period', {
    p_taxpayer: parsed.data.taxpayerId, p_period: parsed.data.periodId, p_reason: parsed.data.reason,
  });
  if (error?.code === '42501') redirect('/contabilidad?error=permiso');
  if (error) redirect('/contabilidad?error=cierre');
  redirect('/contabilidad?cerrado=1');
}

export async function prepareAccountingProvision(formData: FormData) {
  const parsed = z.object({
    id: z.uuid(), taxpayerId: z.uuid(), periodId: z.uuid(), entryDate: z.iso.date(),
    description: z.string().trim().min(2).max(180), amount: z.string().regex(/^\d{1,16}(\.\d{1,2})?$/),
    dueDate: z.iso.date().nullable(), expenseAccountId: z.uuid(), liabilityAccountId: z.uuid(), idempotencyKey: z.uuid(),
  }).safeParse({
    id: formData.get('id'), taxpayerId: formData.get('taxpayer_id'), periodId: formData.get('period_id'),
    entryDate: formData.get('entry_date'), description: formData.get('description'), amount: formData.get('amount'),
    dueDate: formData.get('due_date') || null, expenseAccountId: formData.get('expense_account_id'),
    liabilityAccountId: formData.get('liability_account_id'), idempotencyKey: formData.get('idempotency_key'),
  });
  if (!parsed.success) redirect('/contabilidad?error=datos');
  const supabase = await requireUser();
  const { error } = await supabase.rpc('prepare_accounting_provision', {
    p_id: parsed.data.id, p_taxpayer: parsed.data.taxpayerId, p_period: parsed.data.periodId,
    p_entry_date: parsed.data.entryDate, p_description: parsed.data.description, p_amount: parsed.data.amount,
    p_due_date: parsed.data.dueDate, p_expense_account: parsed.data.expenseAccountId,
    p_liability_account: parsed.data.liabilityAccountId, p_idempotency_key: parsed.data.idempotencyKey,
  });
  if (error?.code === '42501') redirect('/contabilidad?error=permiso');
  if (error) redirect('/contabilidad?error=provision');
  redirect('/contabilidad?borrador=1');
}

export async function registerAccountingDocument(formData: FormData) {
  const parsed = z.object({
    id: z.uuid(), taxpayerId: z.uuid(), kind: z.enum(['purchase', 'sale']), type: z.string().trim().min(1).max(40),
    series: z.string().trim().min(1).max(30), number: z.string().trim().min(1).max(40),
    issueDate: z.iso.date(), counterparty: z.string().trim().min(2).max(180),
    taxpayerIdCounterparty: z.string().trim().regex(/^\d{8,15}$/).optional(),
    amount: z.string().regex(/^\d{1,16}(\.\d{1,2})?$/),
    tax: z.string().regex(/^\d{1,16}(\.\d{1,2})?$/),
    condition: z.enum(['cash', 'credit', 'unclassified']),
    currency: z.enum(['PEN','USD','EUR']),
    rate: z.string().regex(/^\d{1,10}(\.\d{1,8})?$/),
    periodId: z.uuid().optional(),
  }).safeParse({
    id: formData.get('id'), taxpayerId: formData.get('taxpayer_id'), kind: formData.get('kind'),
    type: formData.get('document_type'), series: formData.get('series'), number: formData.get('number'),
    issueDate: formData.get('issue_date'), counterparty: formData.get('counterparty'),
    taxpayerIdCounterparty: formData.get('counterparty_tax_id') || undefined, amount: formData.get('amount'),
    tax: formData.get('tax') || '0', condition: formData.get('payment_condition') || 'unclassified',
    currency: formData.get('currency') || 'PEN', rate: formData.get('exchange_rate') || '1',
    periodId: formData.get('period_id') || undefined,
  });
  if (!parsed.success) redirect('/contabilidad?error=datos');
  const { amount, tax, condition, taxpayerId, periodId, currency, rate, kind, taxpayerIdCounterparty } = parsed.data;
  const Exact = Decimal.clone({ precision: 48 });
  const conversion = new Exact(rate);
  const base = new Exact(amount).minus(tax);
  const scope = periodId ? `taxpayer=${taxpayerId}&period=${periodId}&` : '';
  if (!base.gt(0) || !conversion.gt(0) || (currency === 'PEN' && !conversion.eq(1))
    || (kind === 'purchase' && !taxpayerIdCounterparty)) redirect(`/contabilidad?${scope}error=datos`);
  const supabase = await requireUser();
  const { error } = await supabase.rpc('register_accounting_document', {
    p_id: parsed.data.id, p_taxpayer: parsed.data.taxpayerId, p_kind: parsed.data.kind,
    p_type: parsed.data.type, p_series: parsed.data.series, p_number: parsed.data.number,
    p_issue_date: parsed.data.issueDate, p_counterparty: parsed.data.counterparty,
    p_counterparty_tax_id: taxpayerIdCounterparty || null, p_currency: currency,
    p_exchange_rate: rate, p_base: base.toFixed(2), p_tax: tax,
    p_total: new Exact(amount).times(conversion).toFixed(2, Decimal.ROUND_HALF_UP), p_condition: condition,
  });
  if (error?.code === '42501') redirect(`/contabilidad?${scope}error=permiso`);
  if (error?.code === '23505') redirect(`/contabilidad?${scope}error=duplicado`);
  if (error) redirect(`/contabilidad?${scope}error=documento`);
  redirect(`/contabilidad?${scope}documento=1`);
}

const workspaceScope = { taxpayer_id: z.uuid(), period_id: z.uuid() };

function workspaceRedirect(scope: { taxpayer_id: string; period_id: string }, state: string): never {
  redirect(`/contabilidad?taxpayer=${scope.taxpayer_id}&period=${scope.period_id}&${state}`);
}

export async function reopenAccountingPeriod(form: FormData) {
  const result = z.object({ ...workspaceScope, reason: z.string().trim().min(3).max(240) })
    .safeParse(Object.fromEntries(form));
  if (!result.success) redirect('/contabilidad?error=datos');
  const input = result.data;
  const client = await requireUser();
  const { error } = await client.rpc('reopen_accounting_period', {
    p_taxpayer: input.taxpayer_id, p_period: input.period_id, p_reason: input.reason,
  });
  workspaceRedirect(input, error ? 'error=reapertura' : 'reabierto=1');
}

export async function reviewAccountingDocument(form: FormData) {
  const result = z.object({
    ...workspaceScope, document_id: z.uuid(), status: z.enum(['in_review','accepted','observed']),
    reason: z.string().trim().max(240).optional(),
  }).safeParse(Object.fromEntries(form));
  if (!result.success) redirect('/contabilidad?error=datos');
  const input = result.data;
  const client = await requireUser();
  const { error } = await client.rpc('review_accounting_document', {
    p_document: input.document_id, p_status: input.status, p_reason: input.reason || null,
  });
  workspaceRedirect(input, error ? 'error=revision' : 'revisado=1');
}

export async function prepareAccountingDocumentEntry(form: FormData) {
  const result = z.object({
    ...workspaceScope, document_id: z.uuid(), key: z.uuid(), base_account: z.uuid(),
    counterpart_account: z.uuid(), tax_account: z.union([z.uuid(), z.literal('')]).optional(),
  }).safeParse(Object.fromEntries(form));
  if (!result.success) redirect('/contabilidad?error=datos');
  const input = result.data;
  const client = await requireUser();
  const { error } = await client.rpc('prepare_accounting_document_entry', {
    p_document: input.document_id, p_period: input.period_id, p_base_account: input.base_account,
    p_counterpart_account: input.counterpart_account, p_tax_account: input.tax_account || null,
    p_idempotency_key: input.key,
  });
  workspaceRedirect(input, error ? 'error=asiento_documento' : 'borrador=1');
}

export async function reconcileBankEntry(form: FormData) {
  const result = z.object({
    ...workspaceScope, movement_id: z.uuid(), entry_id: z.uuid(),
  }).safeParse(Object.fromEntries(form));
  if (!result.success) redirect('/contabilidad?error=datos');
  const input = result.data;
  const client = await requireUser();
  const { data: candidate } = await client.from('accounting_bank_candidates').select('statement_ref, statement_date, amount')
    .eq('taxpayer_id', input.taxpayer_id).eq('period_id', input.period_id)
    .eq('movement_id', input.movement_id).eq('journal_entry_id', input.entry_id).maybeSingle();
  if (!candidate) workspaceRedirect(input, 'error=conciliacion');
  const { error } = await client.rpc('reconcile_accounting_movement', {
    p_taxpayer: input.taxpayer_id, p_movement: input.movement_id, p_entry: input.entry_id,
    p_reference: candidate.statement_ref, p_date: candidate.statement_date, p_amount: candidate.amount,
  });
  workspaceRedirect(input, error ? 'error=conciliacion' : 'conciliado=1');
}
