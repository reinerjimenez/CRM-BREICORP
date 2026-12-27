import Link from 'next/link';
import { randomUUID } from 'node:crypto';
import type { ReactNode } from 'react';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { prepareOpeningBalance, saveAccountingSetup } from '@/modules/accounting/setup-actions';

type Search = Record<string, string | string[] | undefined>;
type Account = { id: string; code: string; name: string; account_type: string };

function SetupForm({ title, kind, taxpayer, chart, children }: {
  title: string; kind: string; taxpayer?: string; chart?: string; children: ReactNode;
}) {
  return <section className="crm-panel">
    <h2>{title}</h2>
    <form action={saveAccountingSetup} className="auth-form">
      <input type="hidden" name="kind" value={kind}/>
      {taxpayer && <input type="hidden" name="taxpayer" value={taxpayer}/>}
      {chart && <input type="hidden" name="chart_id" value={chart}/>}
      {children}
      <button type="submit">Guardar {title.toLowerCase()}</button>
    </form>
  </section>;
}

function AccountField({ name, label, accounts }: { name: string; label: string; accounts: Account[] }) {
  return <label>{label}<select required name={name} defaultValue=""><option value="" disabled>Selecciona una cuenta</option>
    {accounts.map((a) => <option key={a.id} value={a.id}>{a.code} · {a.name}</option>)}
  </select></label>;
}

export default async function AccountingSetup({ searchParams }: { searchParams: Promise<Search> }) {
  const query = await searchParams;
  const supabase = await createClient();
  const [{ data: companies }, { data: taxpayers, error: taxpayerError }] = await Promise.all([
    supabase.from('companies').select('id, name').eq('status', 'active').order('name'),
    supabase.from('accounting_taxpayers').select('id, taxpayer_id, legal_name, company_id, is_internal')
      .eq('active', true).order('legal_name'),
  ]);
  const selected = taxpayers?.find((t) => t.id === query.taxpayer) ?? taxpayers?.[0];

  const [companyPermissions, writeResult, assurance] = await Promise.all([
    Promise.all((companies ?? []).map(async (company) => {
      const [{ data: owner }, { data: writer }] = await Promise.all([
        supabase.rpc('has_permission', { required_permission: 'identity.manage', target_company: company.id }),
        supabase.rpc('has_permission', { required_permission: 'accounting.write', target_company: company.id }),
      ]);
      return owner && writer ? company : null;
    })),
    selected ? supabase.rpc('has_permission', {
      required_permission: 'accounting.write', target_company: selected.company_id, target_taxpayer: selected.taxpayer_id,
    }) : Promise.resolve({ data: false }),
    supabase.auth.mfa.getAuthenticatorAssuranceLevel(),
  ]);
  const availableCompanies = companyPermissions.filter((company) => company !== null);
  if (!taxpayers?.length && !availableCompanies.length && !taxpayerError) redirect('/contabilidad');

  const verified = assurance.data?.currentLevel === 'aal2';
  const canWrite = verified && writeResult.data === true;
  const [{ data: charts, error: chartError }, { data: periods }, { data: categories }, { data: mappings }, { data: assets }, { data: dimensions }] = selected ? await Promise.all([
    supabase.from('accounting_chart_versions').select('id, version, status, valid_from, valid_until')
      .eq('taxpayer_id', selected.id).order('valid_from', { ascending: false }),
    supabase.from('accounting_periods').select('id, starts_on, ends_on, status').eq('taxpayer_id', selected.id).order('starts_on', { ascending: false }),
    selected.is_internal ? supabase.from('finance_categories').select('id, name, flow_type').eq('company_id', selected.company_id)
      .eq('active', true).order('name') : Promise.resolve({ data: [] }),
    supabase.from('accounting_event_mappings').select('id, event_type, category_id').eq('taxpayer_id', selected.id).eq('active', true),
    supabase.from('accounting_fixed_assets').select('id, name, useful_life_months').eq('taxpayer_id', selected.id).eq('active', true).order('name'),
    supabase.from('accounting_dimensions').select('id, code, name').eq('taxpayer_id', selected.id).eq('active', true).order('name'),
  ]) : [{ data: [], error: null }, { data: [] }, { data: [] }, { data: [] }, { data: [] }, { data: [] }];
  const dimensionIds = (dimensions ?? []).map((dimension) => dimension.id);
  const { data: dimensionValues } = dimensionIds.length ? await supabase.from('accounting_dimension_values')
    .select('id, dimension_id, code, name').in('dimension_id', dimensionIds).eq('active', true).order('code') : { data: [] };
  const chart = charts?.find((item) => item.id === query.chart) ?? charts?.[0];
  const { data: accounts, error: accountError } = chart ? await supabase.from('accounting_accounts')
    .select('id, code, name, account_type').eq('chart_version_id', chart.id).eq('active', true).eq('allows_posting', true).order('code')
    : { data: [], error: null };
  const assetAccounts = (accounts ?? []).filter((a) => a.account_type === 'asset');
  const expenseAccounts = (accounts ?? []).filter((a) => a.account_type === 'expense');
  const openingAccounts = (accounts ?? []).filter((a) => ['asset', 'liability', 'equity'].includes(a.account_type));
  const openingPeriods = chart?.status === 'active' ? (periods ?? []).filter((p) => p.status === 'open'
    && p.starts_on >= chart.valid_from && (!chart.valid_until || p.starts_on <= chart.valid_until)) : [];

  return <section className="dashboard">
    <p className="eyebrow">CONTABILIDAD GENERAL</p><h1>Configuración contable</h1>
    <p><Link href={selected ? '/contabilidad?taxpayer=' + selected.id : '/contabilidad'}>Volver al diario</Link></p>
    {query.guardado && <p className="notice" role="status">Configuración guardada.</p>}
    {query.error && <p className="error" role="alert">{
      query.error === 'conflicto' ? 'Ya existe un registro con esos datos o las fechas se superponen.'
        : query.error === 'permiso' ? 'Tu usuario debe tener permiso para este RUC y verificar el segundo factor.'
          : 'No se pudo guardar. Revisa los campos y que las cuentas y categorías pertenezcan al ámbito seleccionado.'
    }</p>}
    {(taxpayerError || chartError || accountError) && <p className="error" role="alert">No se pudo cargar parte de la configuración.</p>}
    {!verified && <p className="notice">Las modificaciones requieren verificación en dos pasos.</p>}
    <div className="accounting-grid">
      {!!taxpayers?.length && <section className="crm-panel"><h2>RUC y plan de cuentas</h2>
        <form method="get" className="auth-form">
          <label>Contribuyente<select name="taxpayer" key={selected?.id} defaultValue={selected?.id}>
            {taxpayers.map((t) => <option key={t.id} value={t.id}>{t.legal_name} · {t.taxpayer_id}</option>)}
          </select></label><button>Cambiar RUC</button>
        </form>
        {!!charts?.length && <form method="get" className="auth-form">
          <input type="hidden" name="taxpayer" value={selected?.id}/>
          <label>Versión<select name="chart" key={chart?.id} defaultValue={chart?.id}>
            {charts.map((c) => <option key={c.id} value={c.id}>{c.version} · {c.valid_from} a {c.valid_until ?? 'sin fin'}</option>)}
          </select></label><button>Consultar versión</button>
        </form>}
        {chart && <ul className="mt-4">{accounts?.map((a) => <li key={a.id}>{a.code} · {a.name}</li>)}</ul>}
      </section>}
      {verified && !!availableCompanies.length && <SetupForm title="Contribuyente" kind="taxpayer">
        <label>Empresa<select required name="company_id">{availableCompanies.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}</select></label>
        <label>RUC<input name="ruc" inputMode="numeric" pattern="[0-9]{11}" maxLength={11} required/></label>
        <label>Razón social<input name="name" minLength={2} maxLength={180} required/></label>
      </SetupForm>}
      {selected && canWrite && <>
        <SetupForm title="Dimensión" kind="dimension" taxpayer={selected.id}>
          <label>Código<input name="code" maxLength={40} required/></label>
          <label>Nombre<input name="name" minLength={2} maxLength={120} required/></label>
          <label>Tipo<select name="dimension_type"><option value="cost_center">Centro de costo</option><option value="project">Proyecto</option>
            <option value="area">Área</option><option value="line">Línea</option></select></label>
        </SetupForm>
        {!!dimensions?.length && <SetupForm title="Valor de dimensión" kind="dimension_value" taxpayer={selected.id}>
          <label>Dimensión<select name="dimension_id" required>{dimensions.map((item) => <option key={item.id} value={item.id}>{item.code} · {item.name}</option>)}</select></label>
          <label>Código<input name="code" maxLength={40} required/></label>
          <label>Nombre<input name="name" minLength={2} maxLength={120} required/></label>
        </SetupForm>}
        {openingAccounts.length >= 2 && openingPeriods.length > 0 && <section className="crm-panel">
          <h2>Saldos iniciales</h2>
          <p>Prepara un asiento de apertura por periodo. Completa entre dos y ocho líneas y deja las demás vacías.</p>
          <form action={prepareOpeningBalance} className="auth-form">
            <input type="hidden" name="taxpayer" value={selected.id}/>
            <input type="hidden" name="key" value={randomUUID()}/>
            <label>Periodo abierto<select name="period" required>
              {openingPeriods.map((p) => <option key={p.id} value={p.id}>{p.starts_on} a {p.ends_on}</option>)}
            </select></label>
            <label>Referencia del saldo de apertura<input name="reference" minLength={2} maxLength={150} required/></label>
            {Array.from({ length: 8 }, (_, index) => <fieldset key={index} className="grid grid-cols-2 gap-2">
              <legend>Línea {index + 1}</legend>
              <label className="col-span-2">Cuenta<select name="account_id" defaultValue="" required={index < 2}>
                <option value="">Selecciona una cuenta</option>
                {openingAccounts.map((a) => <option key={a.id} value={a.id}>{a.code} · {a.name}</option>)}
              </select></label>
              <label>Debe<input name="debit" type="number" min="0" step="0.01"/></label>
              <label>Haber<input name="credit" type="number" min="0" step="0.01"/></label>
            </fieldset>)}
            <button>Preparar apertura para revisión</button>
          </form>
        </section>}
        <SetupForm title="Periodo" kind="period" taxpayer={selected.id}>
          <label>Inicio<input name="starts_on" type="date" required/></label>
          <label>Fin<input name="ends_on" type="date" required/></label>
        </SetupForm>
        <SetupForm title="Versión del plan" kind="chart" taxpayer={selected.id}>
          <p>Registra la referencia del plan aprobado. Cada versión tiene una vigencia propia.</p>
          <label>Versión<input name="version" maxLength={40} required/></label>
          <label>Referencia de aprobación<input name="source_reference" maxLength={180} required/></label>
          <label>Vigente desde<input name="starts_on" type="date" required/></label>
          <label>Vigente hasta<input name="ends_on" type="date" required/></label>
        </SetupForm>
        {chart && <SetupForm title="Cuenta" kind="account" taxpayer={selected.id} chart={chart.id}>
          <p>Versión {chart.version}</p>
          <label>Código<input name="code" inputMode="numeric" pattern="[0-9]{2,10}" maxLength={10} required/></label>
          <label>Nombre<input name="name" minLength={2} maxLength={180} required/></label>
          <label>Tipo<select name="account_type">
            <option value="asset">Activo</option><option value="liability">Pasivo</option><option value="equity">Patrimonio</option>
            <option value="income">Ingreso</option><option value="expense">Gasto</option>
          </select></label>
        </SetupForm>}
        {chart?.status === 'active' && !!categories?.length && (accounts?.length ?? 0) >= 2 && <SetupForm title="Mapeo de tesorería" kind="mapping" taxpayer={selected.id} chart={chart.id}>
          <label>Operación<select name="event_type"><option value="finance.income">Ingreso</option><option value="finance.expense">Gasto</option></select></label>
          <label>Categoría<select required name="category_id">{categories.map((c) => <option key={c.id} value={c.id}>{c.name} · {c.flow_type === 'both' ? 'Ingreso o gasto' : c.flow_type === 'income' ? 'Ingreso' : 'Gasto'}</option>)}</select></label>
          <AccountField label="Cuenta de caja o banco" name="account_a" accounts={accounts ?? []}/>
          <AccountField label="Contrapartida" name="account_b" accounts={accounts ?? []}/>
        </SetupForm>}
        {chart?.status === 'active' && assetAccounts.length >= 2 && expenseAccounts.length > 0 && <SetupForm title="Activo fijo" kind="asset" taxpayer={selected.id} chart={chart.id}>
          <label>Nombre<input name="name" minLength={2} maxLength={180} required/></label>
          <label>Fecha de adquisición<input name="acquired_on" type="date" required/></label>
          <label>Fecha de puesta en servicio<input name="placed_in_service_on" type="date" required/></label>
          <label>Costo<input name="cost" type="number" min="0.01" step="0.01" required/></label>
          <label>Valor residual<input name="residual_value" type="number" min="0" step="0.01" defaultValue="0" required/></label>
          <label>Vida útil aprobada en meses<input name="life_months" type="number" min="1" max="1200" step="1" required/></label>
          <AccountField label="Cuenta del activo" name="account_a" accounts={assetAccounts}/>
          <AccountField label="Cuenta de gasto" name="account_b" accounts={expenseAccounts}/>
          <AccountField label="Cuenta de depreciación acumulada" name="account_c" accounts={assetAccounts}/>
        </SetupForm>}
      </>}
      {selected && <section className="crm-panel"><h2>Configuración registrada</h2>
        <h3>Dimensiones</h3><ul>{dimensions?.map((d) => <li key={d.id}>{d.name}<ul className="pl-4">
          {dimensionValues?.filter((value) => value.dimension_id === d.id).map((value) => <li key={value.id}>{value.code} · {value.name}</li>)}
        </ul></li>)}</ul>
        <h3>Periodos</h3><ul>{periods?.map((p) => <li key={p.id}>{p.starts_on} a {p.ends_on} · {p.status === 'closed' ? 'Cerrado' : 'Abierto'}</li>)}</ul>
        <h3 className="mt-4">Mapeos</h3><ul>{mappings?.map((m) => <li key={m.id}>{m.event_type === 'finance.income' ? 'Ingreso' : 'Gasto'} · {categories?.find((c) => c.id === m.category_id)?.name ?? 'Categoría registrada'}</li>)}</ul>
        <h3 className="mt-4">Activos fijos</h3><ul>{assets?.map((a) => <li key={a.id}>{a.name} · {a.useful_life_months} meses</li>)}</ul>
      </section>}
    </div>
  </section>;
}
