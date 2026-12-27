'use server';

import { redirect } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

const route='/capital/creditos'; const amount=z.string().regex(/^\d{1,14}(\.\d{1,2})?$/); const rate=z.string().regex(/^\d{1,3}(\.\d{1,6})?$/);
async function manager(){
 const supabase=await createClient(); const {data:{user}}=await supabase.auth.getUser(); if(!user) redirect('/acceso');
 const [{data:allowed},assurance]=await Promise.all([supabase.rpc('has_permission',{required_permission:'capital.manage'}),supabase.auth.mfa.getAuthenticatorAssuranceLevel()]);
 if(!allowed||assurance.data?.currentLevel!=='aal2') redirect(`${route}?error=permiso`); return supabase;
}

export async function createLoanContract(form:FormData){
 const x=z.object({application:z.uuid(),proposal:z.uuid(),term:z.coerce.number().int().min(1).max(360)}).safeParse({application:form.get('application_id'),proposal:form.get('proposal_id'),term:form.get('term_months')});
 if(!x.success) redirect(`${route}?error=datos`); const supabase=await manager(); const {data,error}=await supabase.rpc('create_loan_contract',{p_application:x.data.application,p_proposal:x.data.proposal,p_term_months:x.data.term});
 if(error||!data) redirect(`${route}?error=contrato`); redirect(`${route}?contrato=${data}`);
}

export async function addLoanInvestor(form:FormData){
 const x=z.object({contract:z.uuid(),person:z.uuid(),contribution:amount,monthlyRate:rate}).safeParse({contract:form.get('contract_id'),person:form.get('person_id'),contribution:form.get('contribution_amount'),monthlyRate:form.get('monthly_rate')});
 if(!x.success||Number(x.data.contribution)<=0) redirect(`${route}?error=datos`); const supabase=await manager(); const {error}=await supabase.rpc('add_loan_contract_investor',{p_contract:x.data.contract,p_person:x.data.person,p_contribution:x.data.contribution,p_monthly_rate:x.data.monthlyRate});
 if(error) redirect(`${route}?error=aporte`); redirect(`${route}?contrato=${x.data.contract}&aporte=1`);
}

export async function recordDisbursement(form:FormData){
 const x=z.object({contract:z.uuid(),amount,evidence:z.string().trim().min(3).max(240),date:z.iso.date()}).safeParse({contract:form.get('contract_id'),amount:form.get('amount'),evidence:form.get('evidence_reference'),date:form.get('disbursed_at')});
 if(!x.success||Number(x.data.amount)<=0) redirect(`${route}?error=datos`); const supabase=await manager(); const {error}=await supabase.rpc('record_loan_disbursement_evidence',{p_contract:x.data.contract,p_amount:x.data.amount,p_disbursed_at:x.data.date,p_reference:x.data.evidence,p_document:null});
 if(error) redirect(`${route}?error=desembolso`); redirect(`${route}?contrato=${x.data.contract}&evidencia=1`);
}

export async function reviewDisbursement(form:FormData){
 const x=z.object({id:z.uuid(),status:z.enum(['verified','observed']),note:z.string().max(1000).optional()}).safeParse({id:form.get('evidence_id'),status:form.get('status'),note:form.get('review_note')||undefined});
 if(!x.success) redirect(`${route}?error=datos`); const supabase=await manager(); const {error}=await supabase.rpc('review_loan_disbursement',{p_evidence:x.data.id,p_status:x.data.status,p_note:x.data.note??null});
 if(error) redirect(`${route}?error=revision`); redirect(`${route}?evidencia_revisada=1`);
}

export async function activateLoanContract(form:FormData){
 const x=z.object({contract:z.uuid(),firstDue:z.iso.date()}).safeParse({contract:form.get('contract_id'),firstDue:form.get('first_due_date')});
 if(!x.success) redirect(`${route}?error=datos`); const supabase=await manager(); const {error}=await supabase.rpc('activate_loan_contract',{p_contract:x.data.contract,p_first_due_date:x.data.firstDue});
 if(error) redirect(`${route}?error=pendientes`); redirect(`${route}?contrato=${x.data.contract}&activado=1`);
}
