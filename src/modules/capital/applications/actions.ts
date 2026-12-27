'use server';

import { redirect } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

const route='/capital/expedientes';
const numeric=z.string().regex(/^\d{1,14}(\.\d{1,2})?$/);
async function manager(){
  const supabase=await createClient(); const {data:{user}}=await supabase.auth.getUser(); if(!user) redirect('/acceso');
  const [{data:allowed},assurance]=await Promise.all([supabase.rpc('has_permission',{required_permission:'capital.manage'}),supabase.auth.mfa.getAuthenticatorAssuranceLevel()]);
  if(!allowed||assurance.data?.currentLevel!=='aal2') redirect(`${route}?error=permiso`);
  return {supabase,user};
}

export async function createLoanApplication(form:FormData){
  const ownerIds=form.getAll('owner_person_ids').map(String);
  const x=z.object({company:z.uuid(),applicant:z.uuid(),principal:numeric,currency:z.enum(['PEN','USD']),address:z.string().trim().min(5).max(300),registry:z.string().trim().min(3).max(100),appraisal:numeric,appraisalCurrency:z.enum(['PEN','USD']),appraisalDate:z.iso.date(),appraiser:z.string().trim().min(2).max(160),advisor:z.uuid().optional()}).safeParse({company:form.get('company_id'),applicant:form.get('applicant_person_id'),principal:form.get('requested_principal'),currency:form.get('currency'),address:form.get('property_address'),registry:form.get('registry_code'),appraisal:form.get('appraisal_value'),appraisalCurrency:form.get('appraisal_currency'),appraisalDate:form.get('appraisal_date'),appraiser:form.get('appraiser'),advisor:form.get('advisor_person_id')||undefined});
  if(!x.success) redirect(`${route}?error=datos`);
  if(ownerIds.length>30||ownerIds.some(v=>!z.uuid().safeParse(v).success)) redirect(`${route}?error=datos`);
  const {supabase}=await manager(); const {error}=await supabase.rpc('create_loan_application',{p_company:x.data.company,p_applicant:x.data.applicant,p_principal:x.data.principal,p_currency:x.data.currency,p_address:x.data.address,p_registry:x.data.registry,p_appraisal:x.data.appraisal,p_appraisal_currency:x.data.appraisalCurrency,p_appraisal_date:x.data.appraisalDate,p_appraiser:x.data.appraiser,p_owner_ids:ownerIds,p_advisor:x.data.advisor??null});
  if(error) redirect(`${route}?error=${error.code==='42501'?'permiso':'expediente'}`); redirect(`${route}?creado=1`);
}

export async function addApplicationObservation(form:FormData){
  const x=z.object({id:z.uuid(),observation:z.string().trim().min(2).max(2000)}).safeParse({id:form.get('application_id'),observation:form.get('observation')}); if(!x.success) redirect(`${route}?error=datos`);
  const {supabase}=await manager(); const {error}=await supabase.rpc('add_loan_application_observation',{p_application:x.data.id,p_observation:x.data.observation}); if(error) redirect(`${route}?error=observacion`); redirect(`${route}?expediente=${x.data.id}&observacion=1`);
}

export async function uploadApplicationDocument(form:FormData){
  const x=z.object({id:z.uuid(),category:z.enum(['applicant_id','property_title','appraisal_report','owner_consent','other']),owner:z.uuid().optional()}).safeParse({id:form.get('application_id'),category:form.get('category'),owner:form.get('owner_person_id')||undefined});
  const file=form.get('file'); if(!x.success||!(file instanceof File)||file.size<1||file.size>900*1024||!['application/pdf','image/jpeg','image/png'].includes(file.type)) redirect(`${route}?error=archivo`);
  const {supabase,user}=await manager(); const {data:app}=await supabase.from('loan_applications').select('company_id').eq('id',x.data.id).maybeSingle(); if(!app) redirect(`${route}?error=expediente`);
  const ext=file.type==='application/pdf'?'pdf':file.type==='image/png'?'png':'jpg'; const path=`${user.id}/capital/${x.data.id}/${crypto.randomUUID()}.${ext}`;
  const {error:uploadError}=await supabase.storage.from('private-documents').upload(path,file,{contentType:file.type,upsert:false}); if(uploadError) redirect(`${route}?error=archivo`);
  const originalName=file.name.replace(/[\\/\u0000-\u001f]/g,'_').slice(0,160)||'evidencia';
  const {error}=await supabase.rpc('register_loan_application_document',{p_application:x.data.id,p_object_path:path,p_category:x.data.category,p_owner:x.data.owner??null,p_original_name:originalName});
  if(error) redirect(`${route}?error=documento`);
  redirect(`${route}?expediente=${x.data.id}&documento=1`);
}

export async function reviewApplicationDocument(form:FormData){
  const x=z.object({id:z.uuid(),status:z.enum(['accepted','observed']),note:z.string().max(1000).optional()}).safeParse({id:form.get('document_row_id'),status:form.get('review_status'),note:form.get('review_note')||undefined}); if(!x.success) redirect(`${route}?error=datos`);
  const {supabase}=await manager(); const {error}=await supabase.rpc('review_loan_application_document',{p_document:x.data.id,p_status:x.data.status,p_note:x.data.note??null}); if(error) redirect(`${route}?error=revision`); redirect(`${route}?revisado=1`);
}

export async function recordOwnerConsent(form:FormData){
  const x=z.object({id:z.uuid(),owner:z.uuid(),document:z.uuid(),status:z.enum(['approved','rejected'])}).safeParse({id:form.get('application_id'),owner:form.get('owner_person_id'),document:form.get('document_id'),status:form.get('consent_status')}); if(!x.success) redirect(`${route}?error=datos`);
  const {supabase}=await manager(); const {error}=await supabase.rpc('record_loan_owner_consent',{p_application:x.data.id,p_owner:x.data.owner,p_document:x.data.document,p_status:x.data.status}); if(error) redirect(`${route}?error=conformidad`); redirect(`${route}?conformidad=1`);
}

export async function createApplicationProposal(form:FormData){
  const x=z.object({id:z.uuid(),simulation:z.uuid()}).safeParse({id:form.get('application_id'),simulation:form.get('simulation_id')}); if(!x.success) redirect(`${route}?error=datos`);
  const {supabase}=await manager(); const {error}=await supabase.rpc('create_loan_application_proposal',{p_application:x.data.id,p_simulation:x.data.simulation}); if(error) redirect(`${route}?error=propuesta`); redirect(`${route}?propuesta=1`);
}

export async function addApplicationInvestor(form:FormData){
  const x=z.object({id:z.uuid(),person:z.uuid()}).safeParse({id:form.get('application_id'),person:form.get('investor_person_id')}); if(!x.success) redirect(`${route}?error=datos`);
  const {supabase}=await manager(); const {error}=await supabase.rpc('add_loan_application_investor',{p_application:x.data.id,p_person:x.data.person}); if(error) redirect(`${route}?error=inversionista`); redirect(`${route}?inversionista=1`);
}

export async function approveApplicationTerms(form:FormData){
  const id=z.uuid().safeParse(form.get('proposal_id')); if(!id.success) redirect(`${route}?error=datos`);
  const {supabase}=await manager(); const {error}=await supabase.rpc('approve_loan_application_terms',{p_proposal:id.data}); if(error) redirect(`${route}?error=pendientes`); redirect(`${route}?aprobada=1`);
}

export async function formalizeApplication(form:FormData){
  const id=z.uuid().safeParse(form.get('application_id')); if(!id.success) redirect(`${route}?error=datos`);
  const {supabase}=await manager(); const {error}=await supabase.rpc('formalize_loan_application',{p_application:id.data}); if(error) redirect(`${route}?error=pendientes`); redirect(`${route}?formalizada=1`);
}
