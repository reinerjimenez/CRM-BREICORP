import { beforeEach, describe, expect, it, vi } from 'vitest';

const auth=vi.hoisted(()=>({getUser:vi.fn(),mfa:{getAuthenticatorAssuranceLevel:vi.fn()}}));
const rpc=vi.hoisted(()=>vi.fn());
vi.mock('@/lib/supabase/server',()=>({createClient:vi.fn(async()=>({auth,rpc}))}));
vi.mock('next/navigation',()=>({redirect:(path:string)=>{throw new Error(`REDIRECT:${path}`)}}));
import { createLoanApplication } from '@/modules/capital/applications/actions';

const company='11111111-1111-4111-8111-111111111111'; const applicant='22222222-2222-4222-8222-222222222222';
const owner='33333333-3333-4333-8333-333333333333'; const advisor='44444444-4444-4444-8444-444444444444';
const valid=()=>{const form=new FormData();for(const [key,value] of Object.entries({company_id:company,applicant_person_id:applicant,requested_principal:'50000',currency:'PEN',property_address:'123 Demo Street, Lima',registry_code:'PE-REG-7788',appraisal_value:'100000',appraisal_currency:'PEN',appraisal_date:'2026-06-01',appraiser:'Demo Appraiser',advisor_person_id:advisor}))form.set(key,value);form.append('owner_person_ids',owner);return form;};

describe('expedientes hipotecarios',()=>{
  beforeEach(()=>{vi.clearAllMocks();auth.getUser.mockResolvedValue({data:{user:{id:'owner-user'}}});auth.mfa.getAuthenticatorAssuranceLevel.mockResolvedValue({data:{currentLevel:'aal2'}});rpc.mockResolvedValue({data:true,error:null});});
  it('valida la ficha base y envía tasación, solicitante y titulares al servidor',async()=>{
    await expect(createLoanApplication(valid())).rejects.toThrow('REDIRECT:/capital/expedientes?creado=1');
    expect(rpc).toHaveBeenLastCalledWith('create_loan_application',expect.objectContaining({p_company:company,p_applicant:applicant,p_principal:'50000',p_appraisal:'100000',p_owner_ids:[owner],p_advisor:advisor}));
  });
  it('rechaza importes y UUID de titular mal formados sin mutar la base',async()=>{
    const form=valid();form.set('requested_principal','-50');form.append('owner_person_ids','not-a-uuid');
    await expect(createLoanApplication(form)).rejects.toThrow('REDIRECT:/capital/expedientes?error=datos');expect(rpc).not.toHaveBeenCalled();
  });
});
