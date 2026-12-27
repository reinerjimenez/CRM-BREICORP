import { beforeEach, describe, expect, it, vi } from 'vitest';

const auth=vi.hoisted(()=>({getUser:vi.fn(),mfa:{getAuthenticatorAssuranceLevel:vi.fn()}}));
const rpc=vi.hoisted(()=>vi.fn());
vi.mock('@/lib/supabase/server',()=>({createClient:vi.fn(async()=>({auth,rpc}))}));
vi.mock('next/navigation',()=>({redirect:(path:string)=>{throw new Error(`REDIRECT:${path}`)}}));
import { createTariff, runSimulation } from '@/modules/capital/simulation/actions';

describe('acciones de tarifarios',()=>{
  beforeEach(()=>{vi.clearAllMocks();auth.getUser.mockResolvedValue({data:{user:{id:'owner'}}});auth.mfa.getAuthenticatorAssuranceLevel.mockResolvedValue({data:{currentLevel:'aal2'}});rpc.mockResolvedValue({data:true,error:null});});
  it('guarda una tarifa como borrador con sus bases de cálculo',async()=>{
    const form=new FormData(); for(const [key,value] of Object.entries({currency:'PEN',minimum_principal:'10000',maximum_principal:'100000',valid_from:'2026-01-01',borrower_rate:'5',investor_rate:'4',placement_rate:'4',advisor_rate:'2',notary_fee:'750',late_rate:'0',prepayment_rate:'0',extension_rate:'0'}))form.set(key,value);
    await expect(createTariff(form)).rejects.toThrow('REDIRECT:/capital/simulador?tarifa=1');
    expect(rpc).toHaveBeenCalledWith('create_capital_tariff',expect.objectContaining({p_minimum:'10000',p_maximum:'100000',p_borrower_rate:'5',p_investor_rate:'4',p_advisor_rate:'2'}));
  });
  it('rechaza fecha final anterior al inicio sin mutar la base',async()=>{
    const form=new FormData(); for(const [key,value] of Object.entries({currency:'PEN',minimum_principal:'10000',maximum_principal:'100000',valid_from:'2026-12-31',valid_until:'2026-01-01',borrower_rate:'5',investor_rate:'4',placement_rate:'4',advisor_rate:'2',notary_fee:'750',late_rate:'0',prepayment_rate:'0',extension_rate:'0'}))form.set(key,value);
    await expect(createTariff(form)).rejects.toThrow('REDIRECT:/capital/simulador?error=datos'); expect(rpc).not.toHaveBeenCalled();
  });
  it('simula con la fecha de evaluación y deriva valores de tarifa guardada en servidor',async()=>{
    rpc.mockResolvedValueOnce({data:true,error:null}).mockResolvedValueOnce({data:true,error:null}).mockResolvedValueOnce({data:'11111111-1111-4111-8111-111111111111',error:null});
    const form=new FormData();form.set('principal','50000');form.set('currency','PEN');form.set('advisor_present','on');form.set('as_of','2026-06-01');
    await expect(runSimulation(form)).rejects.toThrow('REDIRECT:/capital/simulador?simulacion=11111111-1111-4111-8111-111111111111');
    expect(rpc).toHaveBeenLastCalledWith('simulate_capital_tariff',{p_principal:'50000',p_currency:'PEN',p_advisor_present:true,p_as_of:'2026-06-01'});
  });
});
