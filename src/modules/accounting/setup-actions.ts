'use server';

import { redirect } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

const dates = z.object({ starts_on: z.iso.date(), ends_on: z.iso.date() });
const accountTypes = ['asset', 'liability', 'equity', 'income', 'expense'] as const;
const amount = z.string().regex(/^\d{1,16}(\.\d{1,2})?$/);
const chartAccounts = { chart_id: z.uuid(), account_a: z.uuid(), account_b: z.uuid() };
const catalog = z.discriminatedUnion('kind', [
  z.object({ kind: z.literal('period'), ...dates.shape }),
  z.object({ kind: z.literal('chart'), ...dates.shape, version: z.string().trim().min(1).max(40),
    source_reference: z.string().trim().min(2).max(180) }),
  z.object({ kind: z.literal('account'), chart_id: z.uuid(), code: z.string().regex(/^\d{2,10}$/),
    name: z.string().trim().min(2).max(180), account_type: z.enum(accountTypes) }),
  z.object({ kind: z.literal('mapping'), ...chartAccounts, category_id: z.uuid(),
    event_type: z.enum(['finance.income', 'finance.expense']) }),
  z.object({ kind: z.literal('dimension'), code: z.string().trim().min(1).max(40),
    name: z.string().trim().min(2).max(120), dimension_type: z.enum(['area','cost_center','line','project']) }),
  z.object({ kind: z.literal('dimension_value'), dimension_id: z.uuid(), code: z.string().trim().min(1).max(40),
    name: z.string().trim().min(2).max(120) }),
  z.object({ kind: z.literal('asset'), ...chartAccounts, account_c: z.uuid(),
    name: z.string().trim().min(2).max(180), acquired_on: z.iso.date(), placed_in_service_on: z.iso.date(),
    cost: amount, residual_value: amount, life_months: z.string().regex(/^\d{1,4}$/) }),
]);

const path = '/contabilidad/configuracion';

export async function saveAccountingSetup(form: FormData) {
  const scope = z.uuid().safeParse(form.get('taxpayer'));
  const chart = z.uuid().safeParse(form.get('chart_id'));
  const suffix = scope.success ? '?taxpayer=' + scope.data + (chart.success ? '&chart=' + chart.data : '') : '';
  const finish = (state: string): never => redirect(path + suffix + (suffix ? '&' : '?') + state);
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');

  if (form.get('kind') === 'taxpayer') {
    const input = z.object({
      company_id: z.uuid(), ruc: z.string().trim().regex(/^\d{11}$/), name: z.string().trim().min(2).max(180),
    }).safeParse(Object.fromEntries(form));
    if (!input.success) return finish('error=datos');
    const { data, error } = await supabase.rpc('create_accounting_taxpayer', {
      p_company: input.data.company_id, p_ruc: input.data.ruc, p_name: input.data.name,
    });
    if (error || !data) return finish('error=' + (error?.code === '42501' ? 'permiso' : error?.code === '23505' ? 'conflicto' : 'datos'));
    redirect(path + '?taxpayer=' + data + '&guardado=1');
  }

  const input = catalog.safeParse(Object.fromEntries(form));
  if (!input.success || !scope.success) return finish('error=datos');
  const { kind, ...payload } = input.data;
  const { error } = await supabase.rpc('configure_accounting', { p_taxpayer: scope.data, p_kind: kind, p_data: payload });
  if (error) return finish('error=' + (error.code === '42501' ? 'permiso' : error.code === '23505' ? 'conflicto' : 'datos'));
  return finish('guardado=1');
}

export async function prepareOpeningBalance(form: FormData) {
  const parsed = z.object({ taxpayer: z.uuid(), period: z.uuid(), key: z.uuid(), reference: z.string().trim().min(2).max(150) })
    .safeParse(Object.fromEntries(form));
  if (!parsed.success) redirect(path + '?error=datos');
  const { taxpayer, period, key, reference } = parsed.data;
  const setup = path + '?taxpayer=' + taxpayer;
  const row = z.object({ account_id: z.uuid(), debit: amount, credit: amount });
  const accountIds = form.getAll('account_id');
  const debits = form.getAll('debit');
  const credits = form.getAll('credit');
  if (accountIds.length > 8 || accountIds.length !== debits.length || debits.length !== credits.length) {
    redirect(setup + '&error=datos');
  }
  const rows = z.array(row).min(2).safeParse(accountIds.map((account_id, index) => ({
    account_id, debit: debits[index] || '0', credit: credits[index] || '0',
  })).filter((entry, index) => entry.account_id || debits[index] || credits[index]));
  if (!rows.success) redirect(setup + '&error=datos');

  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { data: found } = await supabase.from('accounting_periods').select('starts_on')
    .eq('id', period).eq('taxpayer_id', taxpayer).eq('status', 'open').maybeSingle();
  if (!found) redirect(setup + '&error=datos');
  const memo = 'Apertura · ' + reference;
  const { error } = await supabase.rpc('prepare_accounting_journal', {
    p_taxpayer: taxpayer, p_period: period, p_entry_date: found.starts_on, p_memo: memo,
    p_source_type: 'opening_balance', p_source_id: period, p_idempotency_key: key,
    p_lines: rows.data.map((entry) => ({ ...entry, description: memo })),
  });
  if (error) redirect(setup + '&error=' + (error.code === '42501' ? 'permiso' : 'datos'));
  redirect('/contabilidad?taxpayer=' + taxpayer + '&period=' + period + '&borrador=1');
}
