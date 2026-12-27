'use server';

import { randomUUID } from 'node:crypto';
import { redirect } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

const route = '/portal';
const idRoute = '/capital/identidades';
const money = z.string().regex(/^\d{1,14}(\.\d{1,2})?$/);
const uuid = z.uuid();

async function authenticatedClient() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/acceso');
  return { supabase, user };
}

function fileKind(file: File) {
  if (!(file instanceof File) || file.size < 1 || file.size > 900 * 1024 || !['application/pdf', 'image/jpeg', 'image/png'].includes(file.type)) return null;
  return file.type === 'application/pdf' ? 'pdf' : file.type === 'image/png' ? 'png' : 'jpg';
}

export async function beginPortalIdentity(form: FormData) {
  const parsed = z.object({ name: z.string().trim().min(2).max(160), roles: z.array(z.enum(['applicant', 'investor'])).min(1) }).safeParse({ name: form.get('requested_name'), roles: form.getAll('requested_roles') });
  if (!parsed.success) redirect(`${route}?error=datos`);
  const { supabase } = await authenticatedClient();
  const { error } = await supabase.rpc('begin_capital_portal_identity', { p_name: parsed.data.name, p_roles: [...new Set(parsed.data.roles)] });
  if (error) redirect(`${route}?error=identidad`);
  redirect(`${route}?identidad=iniciada`);
}

export async function uploadPortalIdentityDocument(form: FormData) {
  const category = z.enum(['government_id', 'selfie', 'address_proof']).safeParse(form.get('category'));
  const file = form.get('file');
  const ext = file instanceof File ? fileKind(file) : null;
  if (!category.success || !(file instanceof File) || !ext) redirect(`${route}?error=archivo`);
  const { supabase, user } = await authenticatedClient();
  const path = `${user.id}/capital-portal/identity/${randomUUID()}.${ext}`;
  const { error: uploadError } = await supabase.storage.from('private-documents').upload(path, file, { contentType: file.type, upsert: false });
  if (uploadError) redirect(`${route}?error=archivo`);
  const name = file.name.replace(/[\\/\u0000-\u001f]/g, '_').slice(0, 160) || 'evidencia';
  const { error } = await supabase.rpc('register_capital_portal_identity_document', { p_path: path, p_category: category.data, p_name: name });
  if (error) { await supabase.storage.from('private-documents').remove([path]); redirect(`${route}?error=documento`); }
  redirect(`${route}?documento=1`);
}

export async function submitPortalIdentity() {
  const { supabase } = await authenticatedClient();
  const { error } = await supabase.rpc('submit_capital_portal_identity');
  if (error) redirect(`${route}?error=revision`);
  redirect(`${route}?revision=1`);
}

export async function submitPortalRequest(form: FormData) {
  const parsed = z.object({ principal: money, currency: z.enum(['PEN', 'USD']), address: z.string().trim().min(5).max(300), registry: z.string().trim().min(3).max(100), appraisal: money, appraisalCurrency: z.enum(['PEN', 'USD']), appraisalDate: z.iso.date(), appraiser: z.string().trim().min(2).max(160) }).safeParse({ principal: form.get('requested_principal'), currency: form.get('currency'), address: form.get('property_address'), registry: form.get('registry_code'), appraisal: form.get('appraisal_value'), appraisalCurrency: form.get('appraisal_currency'), appraisalDate: form.get('appraisal_date'), appraiser: form.get('appraiser') });
  const requirements = [
    { category: 'applicant_id', formName: 'applicant_id_file' },
    { category: 'property_title', formName: 'property_title_file' },
    { category: 'appraisal_report', formName: 'appraisal_report_file' },
  ] as const;
  const files = requirements.map((item) => ({ ...item, file: form.get(item.formName) }));
  if (!parsed.success || files.some((item) => !(item.file instanceof File) || !fileKind(item.file))) redirect(`${route}?error=datos`);
  const { supabase, user } = await authenticatedClient();
  const paths: string[] = [];
  const documents = [];
  for (const item of files) {
    const file = item.file as File;
    const ext = fileKind(file);
    if (!ext) { if (paths.length) await supabase.storage.from('private-documents').remove(paths); redirect(`${route}?error=archivo`); }
    const path = `${user.id}/capital-portal/requests/${randomUUID()}.${ext}`;
    const { error: uploadError } = await supabase.storage.from('private-documents').upload(path, file, { contentType: file.type, upsert: false });
    if (uploadError) { if (paths.length) await supabase.storage.from('private-documents').remove(paths); redirect(`${route}?error=archivo`); }
    paths.push(path);
    documents.push({ category: item.category, path, name: file.name.replace(/[\\/\u0000-\u001f]/g, '_').slice(0, 160) || 'evidencia' });
  }
  const d = parsed.data;
  const { error } = await supabase.rpc('submit_capital_portal_request', { p_id: randomUUID(), p_principal: d.principal, p_currency: d.currency, p_address: d.address, p_registry: d.registry, p_appraisal: d.appraisal, p_appraisal_currency: d.appraisalCurrency, p_appraisal_date: d.appraisalDate, p_appraiser: d.appraiser, p_documents: documents });
  if (error) { await supabase.storage.from('private-documents').remove(paths); redirect(`${route}?error=solicitud`); }
  redirect(`${route}?solicitud=1`);
}

async function privileged(permission: 'identity.manage' | 'capital.manage', destination: string) {
  const { supabase, user } = await authenticatedClient();
  const [{ data: allowed }, assurance] = await Promise.all([supabase.rpc('has_permission', { required_permission: permission }), supabase.auth.mfa.getAuthenticatorAssuranceLevel()]);
  if (!allowed || assurance.data?.currentLevel !== 'aal2') redirect(`${destination}?error=permiso`);
  return { supabase, user };
}

export async function reviewPortalIdentity(form: FormData) {
  const parsed = z.object({ user: uuid, status: z.enum(['verified', 'observed', 'suspended']), person: uuid.nullable(), note: z.string().trim().max(1000) }).safeParse({ user: form.get('user_id'), status: form.get('status'), person: form.get('person_id') || null, note: form.get('note') || '' });
  if (!parsed.success || (parsed.data.status === 'verified' && !parsed.data.person) || (parsed.data.status === 'observed' && parsed.data.note.length < 3)) redirect(`${idRoute}?error=datos`);
  const { supabase } = await privileged('identity.manage', idRoute);
  const { error } = await supabase.rpc('review_capital_portal_identity', { p_user: parsed.data.user, p_status: parsed.data.status, p_person: parsed.data.person, p_note: parsed.data.note || null });
  if (error) redirect(`${idRoute}?error=revision`);
  redirect(`${idRoute}?identidad=1`);
}

export async function reviewPortalRequest(form: FormData) {
  const parsed = z.object({ id: uuid, status: z.enum(['approved', 'observed', 'rejected']), note: z.string().trim().max(1000) }).safeParse({ id: form.get('request_id'), status: form.get('status'), note: form.get('note') || '' });
  if (!parsed.success || (parsed.data.status !== 'approved' && parsed.data.note.length < 3)) redirect(`${idRoute}?error=datos`);
  const { supabase } = await privileged('capital.manage', idRoute);
  const { error } = await supabase.rpc('review_capital_portal_request', { p_request: parsed.data.id, p_status: parsed.data.status, p_note: parsed.data.note || '' });
  if (error) redirect(`${idRoute}?error=solicitud`);
  redirect(`${idRoute}?solicitud=1`);
}
