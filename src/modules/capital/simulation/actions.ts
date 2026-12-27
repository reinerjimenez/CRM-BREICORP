'use server';

import { redirect } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

async function getClient(permission: 'capital.manage' | 'capital.read' = 'capital.manage') {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const [permissionResult, { data: canManage }, assurance] = await Promise.all([
    supabase.rpc('has_permission', { required_permission: permission }),
    supabase.rpc('has_permission', { required_permission: 'capital.manage' }),
    supabase.auth.mfa.getAuthenticatorAssuranceLevel(),
  ]);
  if ((!permissionResult.data && !canManage) || assurance.data?.currentLevel !== 'aal2') redirect('/capital/simulador?error=permiso');
  return supabase;
}

const amount = z.string().regex(/^\d{1,14}(\.\d{1,2})?$/);
const percent = z.string().regex(/^\d{1,3}(\.\d{1,6})?$/);

export async function createTariff(form: FormData) {
  const values = z.object({ currency:z.enum(['PEN','USD']), minimum:amount, maximum:amount, from:z.iso.date(), until:z.iso.date().optional(), borrower:percent, investor:percent, placement:percent, advisor:percent, notary:amount, late:percent, prepayment:percent, extension:percent }).safeParse({
    currency:form.get('currency'), minimum:form.get('minimum_principal'), maximum:form.get('maximum_principal'), from:form.get('valid_from'), until:form.get('valid_until')||undefined,
    borrower:form.get('borrower_rate'), investor:form.get('investor_rate'), placement:form.get('placement_rate'), advisor:form.get('advisor_rate'), notary:form.get('notary_fee'), late:form.get('late_rate'), prepayment:form.get('prepayment_rate'), extension:form.get('extension_rate'),
  });
  if(!values.success || (values.data.until && values.data.until<values.data.from) || Number(values.data.maximum)<Number(values.data.minimum)) redirect('/capital/simulador?error=datos');
  const supabase=await getClient();
  const {error}=await supabase.rpc('create_capital_tariff',{p_currency:values.data.currency,p_minimum:values.data.minimum,p_maximum:values.data.maximum,p_from:values.data.from,p_until:values.data.until??null,p_borrower_rate:values.data.borrower,p_investor_rate:values.data.investor,p_placement_rate:values.data.placement,p_advisor_rate:values.data.advisor,p_notary:values.data.notary,p_late_rate:values.data.late,p_prepayment_rate:values.data.prepayment,p_extension_rate:values.data.extension});
  if(error) redirect('/capital/simulador?error='+(error.code==='42501'?'permiso':'tarifa'));
  redirect('/capital/simulador?tarifa=1');
}

export async function approveTariff(form: FormData) {
  const parsed=z.uuid().safeParse(form.get('tariff_id')); if(!parsed.success) redirect('/capital/simulador?error=datos');
  const supabase=await getClient(); const {error}=await supabase.rpc('approve_capital_tariff',{p_tariff:parsed.data});
  if(error) redirect('/capital/simulador?error='+(error.code==='23P01'?'rango':'permiso'));
  redirect('/capital/simulador?aprobada=1');
}

export async function runSimulation(form: FormData) {
  const parsed=z.object({principal:amount,currency:z.enum(['PEN','USD']),advisor:z.enum(['yes','no']),asOf:z.iso.date()}).safeParse({principal:form.get('principal'),currency:form.get('currency'),advisor:form.get('advisor_present')==='on'?'yes':'no',asOf:form.get('as_of')});
  if(!parsed.success || Number(parsed.data.principal)<=0) redirect('/capital/simulador?error=datos');
  const supabase=await getClient('capital.read'); const {data,error}=await supabase.rpc('simulate_capital_tariff',{p_principal:parsed.data.principal,p_currency:parsed.data.currency,p_advisor_present:parsed.data.advisor==='yes',p_as_of:parsed.data.asOf});
  if(error || !data) redirect('/capital/simulador?error='+(error?.code==='P0002'?'sin_tarifa':'simulacion'));
  redirect('/capital/simulador?simulacion='+data);
}
