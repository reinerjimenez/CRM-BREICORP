import Decimal from 'decimal.js';

export type TariffTerms = {
  borrowerMonthlyRate: string;
  investorMonthlyRate: string;
  placementFeeRate: string;
  advisorCommissionRate: string;
  notaryFee: string;
};

export function calculateSimulation(principalValue: string, terms: TariffTerms, advisorPresent: boolean) {
  const principal = new Decimal(principalValue);
  if (!principal.isFinite() || principal.lte(0)) throw new Error('Principal must be positive');
  const amount = (rate: string) => principal.mul(rate).div(100).toDecimalPlaces(2, Decimal.ROUND_HALF_UP);
  const monthlyInterest = amount(terms.borrowerMonthlyRate);
  const investorInterest = amount(terms.investorMonthlyRate);
  const advisorCommission = amount(terms.advisorCommissionRate);
  return {
    principal: principal.toFixed(2),
    monthlyInterest: monthlyInterest.toFixed(2),
    investorInterest: investorInterest.toFixed(2),
    companyInterest: monthlyInterest.minus(investorInterest).toFixed(2),
    placementFee: amount(terms.placementFeeRate).toFixed(2),
    advisorCommission: advisorPresent ? advisorCommission.toFixed(2) : '0.00',
    companyCommission: advisorPresent ? '0.00' : advisorCommission.toFixed(2),
    notaryFee: new Decimal(terms.notaryFee).toFixed(2),
  };
}
