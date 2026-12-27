import { z } from 'zod';
import { dedupePersonalAlerts } from '@/modules/notifications/alerts';

export const reportFilterSchema = z.object({
  from: z.string().date(),
  to: z.string().date(),
  company: z.string().uuid().optional(),
  department: z.string().uuid().optional(),
  taxpayer: z.string().uuid().optional(),
}).refine((value) => value.from <= value.to, { path: ['to'], message: 'Rango de fechas inválido.' })
  .refine((value) => Date.parse(`${value.to}T00:00:00Z`) - Date.parse(`${value.from}T00:00:00Z`) <= 366 * 86400000, { path: ['to'], message: 'El periodo máximo es de 366 días.' });

export type ReportFilters = z.infer<typeof reportFilterSchema>;
export type MoneyByCurrency = { PEN: number; USD: number };
export type ReportAlert = {
  id: string;
  source: 'obligation' | 'crm_task' | 'service_task' | 'renewal';
  title: string;
  dueOn: string;
  amount: number | null;
  status: string;
  responsible: string;
  companyId: string;
};
export type ReportSnapshot = {
  filters: ReportFilters;
  generatedAt: string;
  financial: { income: MoneyByCurrency; expenses: MoneyByCurrency; operatingResult: MoneyByCurrency };
  commercial: { clients: number; prospects: number; won: number; campaigns: number; campaignCost: number };
  capital: { activePortfolio: MoneyByCurrency; investedCapital: MoneyByCurrency; placements: number; overdueAmount: MoneyByCurrency; commissions: MoneyByCurrency };
  services: { activeProjects: number; openTasks: number; completedTasks: number; productivity: number };
  advances: { issued: MoneyByCurrency; pendingRecovery: MoneyByCurrency; recovered: MoneyByCurrency };
  alerts: ReportAlert[];
};

export function summarizeReport(input: Omit<ReportSnapshot, 'generatedAt' | 'financial' | 'services'> & {
  generatedAt?: string;
  journalLines: Array<{ accountType: string; debit: number; credit: number }>;
  projectRows: Array<{ status: string }>;
  taskRows: Array<{ status: string }>;
  domainIncome?: MoneyByCurrency;
}): ReportSnapshot {
  const income: MoneyByCurrency = {
    PEN: input.journalLines.reduce((sum, row) => sum + (row.accountType === 'income' ? row.credit - row.debit : 0), 0) + (input.domainIncome?.PEN ?? 0),
    USD: input.domainIncome?.USD ?? 0,
  };
  const expenses: MoneyByCurrency = { PEN: input.journalLines.reduce((sum, row) => sum + (row.accountType === 'expense' ? row.debit - row.credit : 0), 0), USD: 0 };
  const completedTasks = input.taskRows.filter((row) => row.status === 'completed').length;
  const activeProjects = input.projectRows.filter((row) => ['planned', 'in_progress', 'paused'].includes(row.status)).length;
  return {
    filters: input.filters,
    generatedAt: input.generatedAt ?? new Date().toISOString(),
    financial: { income, expenses, operatingResult: { PEN: income.PEN - expenses.PEN, USD: income.USD - expenses.USD } },
    commercial: input.commercial,
    capital: input.capital,
    services: {
      activeProjects,
      openTasks: input.taskRows.length - completedTasks,
      completedTasks,
      productivity: input.taskRows.length ? Math.round(completedTasks * 100 / input.taskRows.length) : 0,
    },
    advances: input.advances,
    alerts: dedupePersonalAlerts(input.alerts),
  };
}
