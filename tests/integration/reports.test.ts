import { describe, expect, it, vi } from 'vitest';
import { reportFilterSchema, summarizeReport, type ReportAlert } from '@/modules/reports/contracts';
import { dedupePersonalAlerts } from '@/modules/notifications/alerts';
vi.mock('server-only', () => ({}));
import ExcelJS from 'exceljs';
import { exportReport } from '@/modules/reports/exports';

const filters = { from: '2026-12-01', to: '2026-12-26' };
const alert: ReportAlert = { id: 'ob-1', source: 'obligation', title: 'Pago pendiente', dueOn: '2026-12-20', amount: 250, status: 'pendiente', responsible: 'Tú', companyId: 'co-1' };

describe('reportes gerenciales y alertas', () => {
  it('valida rangos de fecha, empresa y área antes de generar el reporte', () => {
    expect(reportFilterSchema.safeParse(filters).success).toBe(true);
    expect(reportFilterSchema.safeParse({ ...filters, to: '2026-11-30' }).success).toBe(false);
    expect(reportFilterSchema.safeParse({ ...filters, from: '2025-01-01' }).success).toBe(false);
    expect(reportFilterSchema.safeParse({ ...filters, company: 'not-a-uuid' }).success).toBe(false);
  });

  it('deduplica por fuente e id y ordena por vencimiento', () => {
    const values = dedupePersonalAlerts([alert, { ...alert }, { ...alert, id: 'task-1', source: 'service_task', title: 'Tarea', dueOn: '2026-12-19' }]);
    expect(values).toHaveLength(2);
    expect(values[0].id).toBe('task-1');
  });

  it('calcula ingreso propio contable y margen de Capital sin sumar fondos de terceros', () => {
    const report = summarizeReport({
      filters,
      generatedAt: '2026-12-26T12:00:00.000Z',
      journalLines: [
        { accountType: 'income', debit: 0, credit: 4200 },
        { accountType: 'expense', debit: 1200, credit: 0 },
        { accountType: 'liability', debit: 0, credit: 50000 },
      ],
      domainIncome: { PEN: 1200, USD: 0 },
      commercial: { clients: 8, prospects: 5, won: 2, campaigns: 1, campaignCost: 400 },
      capital: { activePortfolio: { PEN: 90000, USD: 0 }, investedCapital: { PEN: 85000, USD: 0 }, placements: 1, overdueAmount: { PEN: 500, USD: 0 }, commissions: { PEN: 220, USD: 0 } },
      advances: { issued: { PEN: 600, USD: 0 }, pendingRecovery: { PEN: 100, USD: 0 }, recovered: { PEN: 500, USD: 0 } },
      projectRows: [{ status: 'in_progress' }, { status: 'completed' }],
      taskRows: [{ status: 'completed' }, { status: 'pending' }, { status: 'blocked' }],
      alerts: [alert],
    });
    expect(report.financial).toEqual({ income: { PEN: 5400, USD: 0 }, expenses: { PEN: 1200, USD: 0 }, operatingResult: { PEN: 4200, USD: 0 } });
    expect(report.services).toEqual({ activeProjects: 1, openTasks: 2, completedTasks: 1, productivity: 33 });
    expect(report.alerts).toEqual([alert]);
  });

  it('exporta Excel y PDF con los filtros del reporte y datos agregados', async () => {
    const report = summarizeReport({
      filters: { ...filters, company: '10000000-0000-4000-8000-000000000001', department: '20000000-0000-4000-8000-000000000001', taxpayer: '30000000-0000-4000-8000-000000000001' },
      journalLines: [{ accountType: 'income', debit: 0, credit: 100 }],
      commercial: { clients: 1, prospects: 1, won: 0, campaigns: 0, campaignCost: 0 },
      capital: { activePortfolio: { PEN: 0, USD: 0 }, investedCapital: { PEN: 0, USD: 0 }, placements: 0, overdueAmount: { PEN: 0, USD: 0 }, commissions: { PEN: 0, USD: 0 } },
      advances: { issued: { PEN: 0, USD: 0 }, pendingRecovery: { PEN: 0, USD: 0 }, recovered: { PEN: 0, USD: 0 } },
      projectRows: [], taskRows: [], alerts: [],
    });
    const spreadsheet = await exportReport(report, 'xlsx');
    const workbook = new ExcelJS.Workbook();
    await workbook.xlsx.load(spreadsheet.bytes as unknown as Parameters<typeof workbook.xlsx.load>[0]);
    expect(workbook.worksheets.map((sheet) => sheet.name)).toEqual(['Resumen', 'Filtros', 'Alertas']);
    expect(workbook.getWorksheet('Filtros')?.getCell('B5').value).toBe(report.filters.department);
    expect(workbook.getWorksheet('Resumen')?.getCell('A2').value).toBe('Ingresos contabilizados (PEN)');
    const pdf = await exportReport(report, 'pdf');
    expect(String.fromCharCode(...Array.from(pdf.bytes as Uint8Array).slice(0, 5))).toBe('%PDF-');
  });
});
