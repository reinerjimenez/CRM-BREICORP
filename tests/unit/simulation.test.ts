import { describe, expect, it } from 'vitest';
import { calculateSimulation } from '@/modules/capital/simulation/calculate';

const terms={borrowerMonthlyRate:'5',investorMonthlyRate:'4',placementFeeRate:'4',advisorCommissionRate:'2',notaryFee:'750'};

describe('simulador hipotecario',()=>{
  it('reparte interés y gastos para el ejemplo de S/ 50 000',()=>{
    expect(calculateSimulation('50000',terms,true)).toEqual({principal:'50000.00',monthlyInterest:'2500.00',investorInterest:'2000.00',companyInterest:'500.00',placementFee:'2000.00',advisorCommission:'1000.00',companyCommission:'0.00',notaryFee:'750.00'});
  });
  it('asigna a Breicorp la comisión si no participa asesor',()=>{
    const result=calculateSimulation('50000',terms,false);
    expect(result.advisorCommission).toBe('0.00');
    expect(result.companyCommission).toBe('1000.00');
  });
  it('redondea a céntimos con decimal exacto y rechaza principal inválido',()=>{
    expect(calculateSimulation('0.10',{...terms,borrowerMonthlyRate:'5'},true).monthlyInterest).toBe('0.01');
    expect(()=>calculateSimulation('0',terms,true)).toThrow('Principal must be positive');
  });
});
