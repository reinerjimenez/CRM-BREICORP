import type { ReportAlert } from '@/modules/reports/contracts';

export function dedupePersonalAlerts(alerts: ReportAlert[]): ReportAlert[] {
  const unique = new Map<string, ReportAlert>();
  for (const alert of alerts) {
    const key = `${alert.source}:${alert.id}`;
    if (!unique.has(key)) unique.set(key, alert);
  }
  return [...unique.values()].sort((a, b) => a.dueOn.localeCompare(b.dueOn) || a.title.localeCompare(b.title));
}
