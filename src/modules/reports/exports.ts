import 'server-only';
import ExcelJS from 'exceljs';
import { PDFDocument, StandardFonts, rgb } from 'pdf-lib';
import type { ReportSnapshot } from './contracts';

const rows = (report: ReportSnapshot) => [
  ['Ingresos contabilizados (PEN)', report.financial.income.PEN],
  ['Ingresos contabilizados (USD)', report.financial.income.USD],
  ['Gastos contabilizados (PEN)', report.financial.expenses.PEN],
  ['Gastos contabilizados (USD)', report.financial.expenses.USD],
  ['Resultado operativo (PEN)', report.financial.operatingResult.PEN],
  ['Resultado operativo (USD)', report.financial.operatingResult.USD],
  ['Clientes creados', report.commercial.clients],
  ['Prospectos creados', report.commercial.prospects],
  ['Oportunidades ganadas', report.commercial.won],
  ['Inversión en campañas', report.commercial.campaignCost],
  ['Cartera activa de créditos (PEN)', report.capital.activePortfolio.PEN],
  ['Cartera activa de créditos (USD)', report.capital.activePortfolio.USD],
  ['Capital aportado por inversionistas (PEN)', report.capital.investedCapital.PEN],
  ['Capital aportado por inversionistas (USD)', report.capital.investedCapital.USD],
  ['Créditos colocados en el periodo', report.capital.placements],
  ['Cuotas vencidas (PEN)', report.capital.overdueAmount.PEN],
  ['Cuotas vencidas (USD)', report.capital.overdueAmount.USD],
  ['Comisiones de asesor (PEN)', report.capital.commissions.PEN],
  ['Comisiones de asesor (USD)', report.capital.commissions.USD],
  ['Proyectos activos', report.services.activeProjects],
  ['Tareas abiertas', report.services.openTasks],
  ['Productividad de tareas (%)', report.services.productivity],
  ['Anticipos otorgados (PEN)', report.advances.issued.PEN],
  ['Anticipos otorgados (USD)', report.advances.issued.USD],
  ['Anticipos por recuperar (PEN)', report.advances.pendingRecovery.PEN],
  ['Anticipos por recuperar (USD)', report.advances.pendingRecovery.USD],
  ['Anticipos recuperados (PEN)', report.advances.recovered.PEN],
  ['Anticipos recuperados (USD)', report.advances.recovered.USD],
];

export async function exportReport(report: ReportSnapshot, format: 'xlsx' | 'pdf') {
  const safeRows = rows(report);
  if (format === 'pdf') {
    const document = await PDFDocument.create();
    const page = document.addPage([595.28, 841.89]);
    const font = await document.embedFont(StandardFonts.Helvetica);
    const bold = await document.embedFont(StandardFonts.HelveticaBold);
    page.drawText('Reporte gerencial Breicorp', { x: 48, y: 790, size: 18, font: bold, color: rgb(0.03, 0.12, 0.24) });
    page.drawText(`Periodo: ${report.filters.from} a ${report.filters.to}`, { x: 48, y: 765, size: 10, font });
    page.drawText(`Generado: ${report.generatedAt}`, { x: 48, y: 749, size: 9, font });
    page.drawText(`Empresa: ${report.filters.company ?? 'Todas las permitidas'} · Área: ${report.filters.department ?? 'Todas las permitidas'}`, { x: 48, y: 733, size: 8, font });
    page.drawText(`RUC contable: ${report.filters.taxpayer ?? 'Consolidado de RUC propios permitidos'}`, { x: 48, y: 720, size: 8, font });
    let y = 690;
    for (const [label, value] of safeRows) {
      page.drawText(String(label), { x: 48, y, size: 10, font });
      page.drawText(typeof value === 'number' ? value.toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 }) : String(value), { x: 420, y, size: 10, font, color: rgb(0.03, 0.12, 0.24) });
      y -= 22;
    }
    const bytes = await document.save();
    return { bytes, contentType: 'application/pdf', extension: 'pdf' };
  }

  const workbook = new ExcelJS.Workbook();
  workbook.creator = 'CRM Breicorp';
  workbook.created = new Date(report.generatedAt);
  const sheet = workbook.addWorksheet('Resumen', { views: [{ state: 'frozen', ySplit: 1 }] });
  sheet.columns = [{ header: 'Indicador', key: 'label', width: 38 }, { header: 'Valor', key: 'value', width: 24 }];
  sheet.addRows(safeRows.map(([label, value]) => ({ label, value })));
  sheet.getRow(1).font = { bold: true, color: { argb: 'FF0B2A4A' } };
  sheet.autoFilter = { from: 'A1', to: 'B1' };
  const filters = workbook.addWorksheet('Filtros');
  filters.columns = [{ header: 'Filtro aplicado', key: 'name', width: 30 }, { header: 'Valor', key: 'value', width: 48 }];
  filters.addRows([
    { name: 'Desde', value: report.filters.from },
    { name: 'Hasta', value: report.filters.to },
    { name: 'Empresa (id)', value: report.filters.company ?? 'Todas las permitidas' },
    { name: 'Área (id)', value: report.filters.department ?? 'Todas las permitidas' },
    { name: 'RUC contable (id)', value: report.filters.taxpayer ?? 'Consolidado de RUC propios permitidos' },
  ]);
  filters.getRow(1).font = { bold: true, color: { argb: 'FF0B2A4A' } };
  const alerts = workbook.addWorksheet('Alertas');
  alerts.columns = [
    { header: 'Tipo', key: 'source', width: 20 },
    { header: 'Alerta', key: 'title', width: 44 },
    { header: 'Vence', key: 'dueOn', width: 16 },
    { header: 'Importe pendiente', key: 'amount', width: 22 },
    { header: 'Estado', key: 'status', width: 18 },
    { header: 'Responsable', key: 'responsible', width: 20 },
  ];
  alerts.addRows(report.alerts.map(({ source, title, dueOn, amount, status, responsible }) => ({ source, title, dueOn, amount, status, responsible })));
  alerts.getRow(1).font = { bold: true, color: { argb: 'FF0B2A4A' } };
  return { bytes: await workbook.xlsx.writeBuffer(), contentType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', extension: 'xlsx' };
}
