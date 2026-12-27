import 'server-only';
import type { MoneyByCurrency, ReportAlert, ReportFilters, ReportSnapshot } from './contracts';
import { summarizeReport } from './contracts';
import { dedupePersonalAlerts } from '@/modules/notifications/alerts';

type Row = Record<string, unknown>;
type QueryResult<T> = { data: T[] | null; error: { message?: string } | null };
type RangeQuery<T> = (from: number, to: number) => PromiseLike<QueryResult<T>>;

async function readAll<T>(query: RangeQuery<T>): Promise<T[]> {
  const rows: T[] = [];
  for (let offset = 0; ; offset += 1000) {
    const { data, error } = await query(offset, offset + 999);
    if (error) throw new Error('REPORT_QUERY_FAILED');
    const page = data ?? [];
    rows.push(...page);
    if (page.length < 1000) return rows;
  }
}

function numberOf(value: unknown): number {
  const valueNumber = typeof value === 'number' ? value : Number(value ?? 0);
  return Number.isFinite(valueNumber) ? valueNumber : 0;
}

function records(value: unknown): Row[] {
  return Array.isArray(value) ? value.filter((item): item is Row => Boolean(item) && typeof item === 'object') : [];
}

function record(value: unknown): Row | undefined {
  if (Array.isArray(value)) return records(value)[0];
  return value && typeof value === 'object' ? value as Row : undefined;
}

function currencyOf(value: unknown): keyof MoneyByCurrency {
  return value === 'USD' ? 'USD' : 'PEN';
}

function moneyTotals(rows: Row[], amount: (row: Row) => number, currency: (row: Row) => unknown): MoneyByCurrency {
  return rows.reduce<MoneyByCurrency>((sum, row) => {
    sum[currencyOf(currency(row))] += amount(row);
    return sum;
  }, { PEN: 0, USD: 0 });
}

async function scopedIds(supabase: Awaited<ReturnType<typeof import('@/lib/supabase/server').createClient>>, department: string | undefined, type: string): Promise<string[] | null> {
  if (!department) return null;
  const { data, error } = await supabase.from('resource_department_scopes').select('resource_id').eq('department_id', department).eq('resource_type', type).limit(5000);
  if (error) throw new Error('REPORT_QUERY_FAILED');
  return (data ?? []).map((row) => row.resource_id as string);
}

async function membershipIds(supabase: Awaited<ReturnType<typeof import('@/lib/supabase/server').createClient>>, department: string | undefined, type: string): Promise<string[] | null> {
  if (!department) return null;
  const { data, error } = await supabase.from('memberships').select('resource_id').eq('department_id', department).eq('resource_type', type).eq('status', 'active').not('resource_id', 'is', null).limit(5000);
  if (error) throw new Error('REPORT_QUERY_FAILED');
  return (data ?? []).map((row) => row.resource_id as string);
}

export async function buildReportSnapshot(
  supabase: Awaited<ReturnType<typeof import('@/lib/supabase/server').createClient>>,
  userId: string,
  filters: ReportFilters,
): Promise<ReportSnapshot> {
  const [canAccounting, canFinance, canCrm, canCapital, canProjects, canServices, canSaas] = await Promise.all([
    supabase.rpc('has_permission', { required_permission: 'accounting.read' }),
    supabase.rpc('has_permission', { required_permission: 'finance.read' }),
    supabase.rpc('has_permission', { required_permission: 'crm.read' }),
    supabase.rpc('has_permission', { required_permission: 'capital.read' }),
    supabase.rpc('has_permission', { required_permission: 'projects.read' }),
    supabase.rpc('has_permission', { required_permission: 'services.read' }),
    supabase.rpc('has_permission', { required_permission: 'saas.read' }),
  ]);
  const { data: visibleTaxpayers } = await supabase.from('accounting_taxpayers').select('id').eq('active', true).eq('is_internal', true).limit(1);
  const accountingAllowed = canAccounting.data === true || Boolean(visibleTaxpayers?.length);
  const canRead = accountingAllowed || [canFinance, canCrm, canCapital, canProjects, canServices, canSaas].some((result) => result.data === true);
  if (!canRead) throw new Error('REPORT_FORBIDDEN');
  if (filters.department) {
    const { data: department } = await supabase.from('departments').select('id,company_id').eq('id', filters.department).maybeSingle();
    if (!department || (filters.company && department.company_id !== filters.company)) throw new Error('REPORT_FORBIDDEN');
  }
  if (filters.taxpayer) {
    const { data: taxpayer } = await supabase.from('accounting_taxpayers').select('id,company_id,is_internal').eq('id', filters.taxpayer).maybeSingle();
    if (!taxpayer || !taxpayer.is_internal || (filters.company && taxpayer.company_id !== filters.company)) throw new Error('REPORT_FORBIDDEN');
  }

  const [operationIds, obligationIds, opportunityIds, prospectIds, peopleIds, crmTaskIds, engagementIds, loanApplicationIds] = await Promise.all([
    scopedIds(supabase, filters.department, 'finance_operations'),
    scopedIds(supabase, filters.department, 'finance_obligations'),
    scopedIds(supabase, filters.department, 'opportunities'),
    scopedIds(supabase, filters.department, 'prospects'),
    scopedIds(supabase, filters.department, 'people'),
    scopedIds(supabase, filters.department, 'crm_tasks'),
    scopedIds(supabase, filters.department, 'service_engagements'),
    membershipIds(supabase, filters.department, 'loan_application'),
  ]);
  const [journals, people, prospects, opportunities, campaigns, obligations, balances, projects, serviceTasks, crmTasks, loanContracts, loanSchedules, scheduleObligations, advanceBalances, renewals, assignedProposals, capitalEvents, recoveryObligations] = await Promise.all([
    accountingAllowed ? readAll<Row>((from, to) => {
      let query = supabase.from('accounting_journal_entries').select('id,entry_date,taxpayer_id,accounting_taxpayers!inner(company_id,is_internal),accounting_journal_lines(debit,credit,accounting_accounts!inner(account_type))').eq('status', 'posted').gte('entry_date', filters.from).lte('entry_date', filters.to).range(from, to);
      if (filters.company) query = query.eq('accounting_taxpayers.company_id', filters.company);
      query = query.eq('accounting_taxpayers.is_internal', true);
      if (filters.taxpayer) query = query.eq('taxpayer_id', filters.taxpayer);
      if (filters.department) query = query.in('source_id', operationIds ?? []);
      return query;
    }) : [],
    canCrm.data ? readAll<Row>((from, to) => {
      let query = supabase.from('people').select('id,company_id,created_at').gte('created_at', `${filters.from}T00:00:00Z`).lte('created_at', `${filters.to}T23:59:59Z`).range(from, to);
      if (filters.company) query = query.eq('company_id', filters.company);
      if (peopleIds) query = query.in('id', peopleIds);
      return query;
    }) : [],
    canCrm.data ? readAll<Row>((from, to) => {
      let query = supabase.from('prospects').select('id,company_id,campaign_id,status,created_at').gte('created_at', `${filters.from}T00:00:00Z`).lte('created_at', `${filters.to}T23:59:59Z`).range(from, to);
      if (filters.company) query = query.eq('company_id', filters.company);
      if (prospectIds) query = query.in('id', prospectIds);
      return query;
    }) : [],
    canCrm.data ? readAll<Row>((from, to) => {
      let query = supabase.from('opportunities').select('id,company_id,stage,estimated_value,created_at').gte('created_at', `${filters.from}T00:00:00Z`).lte('created_at', `${filters.to}T23:59:59Z`).range(from, to);
      if (filters.company) query = query.eq('company_id', filters.company);
      if (opportunityIds) query = query.in('id', opportunityIds);
      return query;
    }) : [],
    canCrm.data ? readAll<Row>((from, to) => {
      let query = supabase.from('campaigns').select('id,company_id,cost,created_at').eq('currency_code', 'PEN').gte('created_at', `${filters.from}T00:00:00Z`).lte('created_at', `${filters.to}T23:59:59Z`).range(from, to);
      if (filters.company) query = query.eq('company_id', filters.company);
      return query;
    }) : [],
    canFinance.data ? readAll<Row>((from, to) => {
      let query = supabase.from('finance_obligations').select('id,company_id,obligation_type,total_amount,due_date,created_by,source_type').not('due_date', 'is', null).lte('due_date', filters.to).eq('created_by', userId).range(from, to);
      if (filters.company) query = query.eq('company_id', filters.company);
      if (obligationIds) query = query.in('id', obligationIds);
      return query;
    }) : [],
    canFinance.data ? readAll<Row>((from, to) => {
      let query = supabase.from('finance_obligation_balances').select('id,pending_amount').range(from, to);
      if (filters.company) query = query.eq('company_id', filters.company);
      return query;
    }) : [],
    canProjects.data || canServices.data ? readAll<Row>((from, to) => {
      let query = supabase.from('service_engagements').select('id,company_id,status,created_at').gte('created_at', `${filters.from}T00:00:00Z`).lte('created_at', `${filters.to}T23:59:59Z`).range(from, to);
      if (filters.company) query = query.eq('company_id', filters.company);
      if (engagementIds) query = query.in('id', engagementIds);
      return query;
    }) : [],
    canProjects.data || canServices.data ? readAll<Row>((from, to) => {
      let query = supabase.from('service_tasks').select('id,company_id,engagement_id,status,assigned_to,due_at').gte('due_at', `${filters.from}T00:00:00Z`).lte('due_at', `${filters.to}T23:59:59Z`).range(from, to);
      if (filters.company) query = query.eq('company_id', filters.company);
      if (engagementIds) query = query.in('engagement_id', engagementIds);
      return query;
    }) : [],
    canCrm.data ? readAll<Row>((from, to) => {
      let query = supabase.from('crm_tasks').select('id,company_id,title,due_at,status,assigned_to').lte('due_at', `${filters.to}T23:59:59Z`).eq('assigned_to', userId).eq('status', 'open').range(from, to);
      if (filters.company) query = query.eq('company_id', filters.company);
      if (crmTaskIds) query = query.in('id', crmTaskIds);
      return query;
    }) : [],
    canCapital.data ? readAll<Row>((from, to) => {
      let query = supabase.from('loan_contracts').select('id,principal,currency,status,activated_at,created_at,application_id,loan_contract_investors(contribution_amount),loan_applications!inner(company_id)').eq('status', 'active').range(from, to);
      if (filters.company) query = query.eq('loan_applications.company_id', filters.company);
      if (loanApplicationIds) query = query.in('application_id', loanApplicationIds);
      return query;
    }) : [],
    canCapital.data ? readAll<Row>((from, to) => {
      let query = supabase.from('loan_schedule').select('id,total_due,due_date,contract_id,loan_contracts!inner(application_id,loan_applications!inner(company_id))').lte('due_date', filters.to).range(from, to);
      if (filters.company) query = query.eq('loan_contracts.loan_applications.company_id', filters.company);
      if (loanApplicationIds) query = query.in('loan_contracts.application_id', loanApplicationIds);
      return query;
    }) : [],
    canCapital.data && canFinance.data ? readAll<Row>((from, to) => supabase.from('loan_schedule_obligations').select('schedule_id,obligation_id').range(from, to)) : [],
    canFinance.data ? readAll<Row>((from, to) => {
      let query = supabase.from('finance_advances').select('id,company_id,amount,recovery_obligation_id,finance_accounts!inner(currency_code)').range(from, to);
      if (filters.company) query = query.eq('company_id', filters.company);
      return query;
    }) : [],
    canSaas.data ? (async () => {
      const companyIds = filters.company ? [filters.company] : (await supabase.from('companies').select('id').eq('status', 'active').limit(100)).data?.map((row) => row.id) ?? [];
      const results = await Promise.all(companyIds.map((companyId) => supabase.rpc('saas_renewal_alerts', { p_company: companyId, p_days: 30 })));
      if (results.some((result) => result.error)) throw new Error('REPORT_QUERY_FAILED');
      return results.flatMap((result, index) => (result.data ?? []).map((row: Row) => ({ ...row, report_company_id: companyIds[index] }))).filter((row: Row) => row.responsible_id === userId).map((row: Row) => ({ id: row.subscription_id, company_id: row.report_company_id, title: 'Renovación de suscripción', due_date: row.ends_on, amount: row.outstanding_amount, status: 'renovación próxima' } as Row));
    })() : [],
    canCapital.data ? readAll<Row>((from, to) => {
      let query = supabase.from('loan_application_proposals').select('terms_snapshot,loan_applications!inner(id,assigned_to,company_id)').eq('status', 'approved').eq('loan_applications.assigned_to', userId).range(from, to);
      if (filters.company) query = query.eq('loan_applications.company_id', filters.company);
      if (loanApplicationIds) query = query.in('loan_applications.id', loanApplicationIds);
      return query;
    }) : [],
    canCapital.data ? readAll<Row>((from, to) => {
      let query = supabase.from('loan_cash_events').select('finance_operation_id,event_type,company_interest,reversed_at,loan_contracts!inner(application_id,currency,loan_applications!inner(company_id)),loan_cash_event_reversals(reversal_operation_id)').gte('occurred_at', `${filters.from}T00:00:00Z`).lte('occurred_at', `${filters.to}T23:59:59Z`).range(from, to);
      if (filters.company) query = query.eq('loan_contracts.loan_applications.company_id', filters.company);
      if (loanApplicationIds) query = query.in('loan_contracts.application_id', loanApplicationIds);
      return query;
    }) : [],
    canFinance.data ? readAll<Row>((from, to) => supabase.from('finance_obligations').select('obligation_allocations(operation_id)').eq('source_type', 'finance_advance').range(from, to)) : [],
  ]);

  const alerts: ReportAlert[] = [];
  if (canFinance.data) {
    const dueRows = obligations.filter((row) => row.created_by === userId && typeof row.due_date === 'string' && row.due_date <= filters.to);
    const balanceById = new Map(balances.map((row) => [String(row.id), numberOf(row.pending_amount)]));
    for (const row of dueRows) {
      const amount = balanceById.get(String(row.id)) ?? numberOf(row.total_amount);
      if (amount <= 0) continue;
      alerts.push({ id: String(row.id), source: 'obligation', title: String(row.obligation_type === 'payable' ? 'Pago pendiente' : 'Cobro pendiente'), dueOn: String(row.due_date), amount, status: 'pendiente', responsible: 'Tú', companyId: String(row.company_id) });
    }
  }
  for (const renewal of renewals) alerts.push({ id: String(renewal.id), source: 'renewal', title: String(renewal.title), dueOn: String(renewal.due_date), amount: numberOf(renewal.amount), status: String(renewal.status), responsible: 'Tú', companyId: String(renewal.company_id) });
  for (const task of crmTasks) alerts.push({ id: String(task.id), source: 'crm_task', title: String(task.title), dueOn: String(task.due_at).slice(0, 10), amount: null, status: String(task.status), responsible: 'Tú', companyId: String(task.company_id) });
  for (const task of serviceTasks.filter((row) => row.assigned_to === userId && row.status !== 'completed')) alerts.push({ id: String(task.id), source: 'service_task', title: 'Tarea de proyecto o servicio', dueOn: String(task.due_at).slice(0, 10), amount: null, status: String(task.status), responsible: 'Tú', companyId: String(task.company_id) });

  const excludedOperations = new Set<string>();
  for (const event of capitalEvents) {
    excludedOperations.add(String(event.finance_operation_id));
    for (const reversal of records(event.loan_cash_event_reversals)) excludedOperations.add(String(reversal.reversal_operation_id));
  }
  for (const obligation of recoveryObligations) for (const allocation of records(obligation.obligation_allocations)) excludedOperations.add(String(allocation.operation_id));
  const reportJournals = journals.filter((entry) => entry.source_type !== 'finance_operation' || !excludedOperations.has(String(entry.source_id)));
  const journalLines = reportJournals.flatMap((entry) => records(entry.accounting_journal_lines).flatMap((line) => records(line.accounting_accounts).map((account) => ({ accountType: String(account.account_type), debit: numberOf(line.debit), credit: numberOf(line.credit) }))));
  const domainIncome = capitalEvents.filter((event) => event.event_type === 'borrower_collection' && !event.reversed_at).reduce<MoneyByCurrency>((sum, event) => {
    const contract = record(event.loan_contracts);
    sum[currencyOf(contract?.currency)] += numberOf(event.company_interest);
    return sum;
  }, { PEN: 0, USD: 0 });
  const activePortfolio = moneyTotals(loanContracts, (row) => numberOf(row.principal), (row) => row.currency);
  const scheduleObligationBySchedule = new Map(scheduleObligations.map((row) => [String(row.schedule_id), String(row.obligation_id)]));
  const balanceById = new Map(balances.map((row) => [String(row.id), numberOf(row.pending_amount)]));
  const contractCurrency = new Map(loanContracts.map((row) => [String(row.id), currencyOf(row.currency)]));
  const overdueAmount = loanSchedules.filter((row) => String(row.due_date) < new Date().toISOString().slice(0, 10)).reduce<MoneyByCurrency>((sum, row) => {
    sum[contractCurrency.get(String(row.contract_id)) ?? 'PEN'] += balanceById.get(scheduleObligationBySchedule.get(String(row.id)) ?? '') ?? 0;
    return sum;
  }, { PEN: 0, USD: 0 });
  const accountCommission = assignedProposals.reduce<MoneyByCurrency>((sum, proposal) => {
    const snapshot = proposal.terms_snapshot as Row | undefined;
    const results = snapshot?.results && typeof snapshot.results === 'object' ? snapshot.results as Row : undefined;
    sum[currencyOf(snapshot?.currency)] += numberOf(results?.advisor_commission);
    return sum;
  }, { PEN: 0, USD: 0 });
  const scopedCampaignIds = new Set(prospects.map((prospect) => String(prospect.campaign_id ?? '')).filter(Boolean));
  const visibleCampaigns = filters.department ? campaigns.filter((campaign) => scopedCampaignIds.has(String(campaign.id))) : campaigns;
  const filteredAlerts = dedupePersonalAlerts(alerts.filter((alert) => !filters.company || alert.companyId === filters.company));

  return summarizeReport({
    filters,
    generatedAt: new Date().toISOString(),
    journalLines,
    domainIncome: filters.department ? { PEN: 0, USD: 0 } : domainIncome,
    projectRows: projects.map((row) => ({ status: String(row.status) })),
    taskRows: serviceTasks.map((row) => ({ status: String(row.status) })),
    commercial: {
      clients: people.length,
      prospects: prospects.length,
      won: opportunities.filter((row) => row.stage === 'won').length,
      campaigns: visibleCampaigns.length,
      campaignCost: visibleCampaigns.reduce((sum, row) => sum + numberOf(row.cost), 0),
    },
    capital: {
      activePortfolio,
      investedCapital: moneyTotals(loanContracts.flatMap((contract) => records(contract.loan_contract_investors).map((investment) => ({ contribution_amount: investment.contribution_amount, currency: contract.currency }))), (row) => numberOf(row.contribution_amount), (row) => row.currency),
      placements: loanContracts.filter((row) => String(row.activated_at ?? '').slice(0, 10) >= filters.from && String(row.activated_at ?? '').slice(0, 10) <= filters.to).length,
      overdueAmount,
      commissions: accountCommission,
    },
    advances: {
      issued: moneyTotals(advanceBalances.filter((row) => !obligationIds || obligationIds.includes(String(row.recovery_obligation_id))), (row) => numberOf(row.amount), (row) => record(row.finance_accounts)?.currency_code),
      pendingRecovery: moneyTotals(advanceBalances.filter((row) => !obligationIds || obligationIds.includes(String(row.recovery_obligation_id))), (row) => balanceById.get(String(row.recovery_obligation_id)) ?? 0, (row) => record(row.finance_accounts)?.currency_code),
      recovered: moneyTotals(advanceBalances.filter((row) => !obligationIds || obligationIds.includes(String(row.recovery_obligation_id))), (row) => Math.max(numberOf(row.amount) - (balanceById.get(String(row.recovery_obligation_id)) ?? 0), 0), (row) => record(row.finance_accounts)?.currency_code),
    },
    alerts: filteredAlerts,
  });
}
