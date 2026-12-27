'use server';
import { redirect } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

const prospectSchema = z.object({
  companyId: z.string().uuid(),
  fullName: z.string().trim().min(2).max(160),
  documentType: z.string().trim().max(24).optional(),
  documentNumber: z.string().trim().max(40).optional(),
  email: z.union([z.literal(''), z.email().max(254)]),
  phone: z.string().trim().max(32).optional(),
});

export async function createProspect(formData: FormData) {
  const parsed = prospectSchema.safeParse({
    companyId: formData.get('company_id'), fullName: formData.get('full_name'),
    documentType: formData.get('document_type') || undefined, documentNumber: formData.get('document_number') || undefined,
    email: formData.get('email') ?? '', phone: formData.get('phone') || undefined,
  });
  if (!parsed.success || Boolean(parsed.data.documentType) !== Boolean(parsed.data.documentNumber)) redirect('/comercial?error=datos');
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { error } = await supabase.rpc('create_prospect', {
    p_company_id: parsed.data.companyId,
    p_full_name: parsed.data.fullName,
    p_document_type: parsed.data.documentType ?? null,
    p_document_number: parsed.data.documentNumber ?? null,
    p_email: parsed.data.email || null,
    p_phone: parsed.data.phone || null,
    p_campaign_id: null,
  });
  if (error?.code === '23505') redirect('/comercial?error=duplicado');
  if (error?.code === '42501') redirect('/comercial?error=permiso');
  if (error) redirect('/comercial?error=fallo');
  redirect('/comercial?creado=1');
}

const opportunitySchema = z.object({ id: z.string().uuid(), stage: z.enum(['new', 'contacted', 'qualified', 'proposal', 'won', 'lost', 'cancelled']) });
export async function updateOpportunityStage(formData: FormData) {
  const parsed = opportunitySchema.safeParse({ id: formData.get('opportunity_id'), stage: formData.get('stage') });
  if (!parsed.success) redirect('/comercial?error=datos');
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { error, count } = await supabase.from('opportunities').update({ stage: parsed.data.stage }, { count: 'exact' }).eq('id', parsed.data.id);
  if (error || count !== 1) redirect('/comercial?error=permiso');
  redirect('/comercial?actualizado=1');
}

export async function createCampaign(formData: FormData) {
  const parsed = z.object({ companyId: z.string().uuid(), name: z.string().trim().min(2).max(120), cost: z.coerce.number().finite().min(0).max(9999999999999999) }).safeParse({
    companyId: formData.get('company_id'), name: formData.get('campaign_name'), cost: formData.get('campaign_cost') || 0,
  });
  if (!parsed.success) redirect('/comercial?error=datos');
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { error } = await supabase.rpc('create_campaign', { p_company_id: parsed.data.companyId, p_name: parsed.data.name, p_cost: parsed.data.cost });
  if (error?.code === '42501') redirect('/comercial?error=permiso');
  if (error) redirect('/comercial?error=fallo');
  redirect('/comercial?campana=1');
}

export async function createFollowUp(formData: FormData) {
  const submittedDueAt = String(formData.get('due_at') ?? '');
  const parsed = z.object({ prospectId: z.string().uuid(), title: z.string().trim().min(2).max(160), dueAt: z.iso.datetime({ offset: true }) }).safeParse({
    prospectId: formData.get('prospect_id'), title: formData.get('task_title'), dueAt: /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(submittedDueAt) ? `${submittedDueAt}:00-05:00` : submittedDueAt,
  });
  if (!parsed.success) redirect('/comercial?error=datos');
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  const { error } = await supabase.rpc('create_follow_up', { p_prospect_id: parsed.data.prospectId, p_title: parsed.data.title, p_due_at: parsed.data.dueAt });
  if (error?.code === '42501') redirect('/comercial?error=permiso');
  if (error) redirect('/comercial?error=fallo');
  redirect('/comercial?seguimiento=1');
}
