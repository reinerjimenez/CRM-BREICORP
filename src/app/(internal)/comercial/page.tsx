import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { createCampaign, createFollowUp, createProspect, updateOpportunityStage } from '@/modules/crm/actions';

const stageNames: Record<string, string> = { new: 'Nuevo', contacted: 'Contactado', qualified: 'Calificado', proposal: 'Propuesta', won: 'Ganado', lost: 'Perdido', cancelled: 'Cancelado' };

export default async function CommercialPage({ searchParams }: { searchParams: Promise<Record<string, string | string[] | undefined>> }) {
  const query = await searchParams;
  const supabase = await createClient();
  const { data: allowed } = await supabase.rpc('has_permission', { required_permission: 'crm.read' });
  if (!allowed) redirect('/inicio');
  const page = typeof query.pagina === 'string' && /^[1-9]\d{0,3}$/.test(query.pagina) ? Number(query.pagina) : 1;
  const company = typeof query.empresa === 'string' && /^[0-9a-f-]{36}$/i.test(query.empresa) ? query.empresa : '';
  const stage = typeof query.etapa === 'string' && Object.hasOwn(stageNames, query.etapa) ? query.etapa : '';
  const pageSize = 25;
  const opportunityFields = stage
    ? 'opportunities!opportunities_prospect_id_fkey!inner(id, stage, assigned_to)'
    : 'opportunities!opportunities_prospect_id_fkey(id, stage, assigned_to)';
  const prospectQuery = supabase.from('prospects')
    .select(`id, company_id, owner_id, status, created_at, people(full_name, document_type, document_number), ${opportunityFields}` as 'id, company_id, owner_id, status, created_at, people(full_name, document_type, document_number), opportunities(id, stage, assigned_to)')
    .order('created_at', { ascending: false }).order('id', { ascending: false });
  if (company) prospectQuery.eq('company_id', company);
  if (stage) prospectQuery.eq('opportunities.stage', stage);
  const pageUrl = (number: number) => '/comercial?' + new URLSearchParams({ pagina: String(number), empresa: company, etapa: stage });
  const [{ data: companies }, { data: prospectRows, error: prospectError }, { data: campaigns }, { data: tasks }] = await Promise.all([
    supabase.from('companies').select('id, name').order('name'),
    prospectQuery.range((page - 1) * pageSize, page * pageSize),
    supabase.from('campaigns').select('id, company_id, name, cost, currency_code, status').order('created_at', { ascending: false }).limit(20),
    supabase.from('crm_tasks').select('id, title, due_at, status').eq('status', 'open').order('due_at').limit(20),
  ]);
  const prospects = prospectRows?.slice(0, pageSize);
  return <section className="dashboard"><p className="eyebrow">DIRECTORIO Y PROSPECTOS</p><h1>Comercial</h1><p className="description">Prospectos, responsables e historial de oportunidades.</p>
    {(query.error || query.creado || query.actualizado || query.campana || query.seguimiento) && <p className={query.error ? 'error' : 'notice'} role={query.error ? 'alert' : 'status'}>{query.error === 'duplicado' ? 'Ya existe una persona con ese documento en la empresa.' : query.error ? 'No se pudo completar la operación; verifica permisos y datos.' : query.creado ? 'Prospecto creado y asignado.' : query.campana ? 'Campaña registrada.' : query.seguimiento ? 'Seguimiento programado.' : 'Etapa actualizada.'}</p>}
    <div className="crm-grid"><section className="crm-panel"><h2>Nuevo prospecto</h2><form action={createProspect} className="auth-form">
      <label htmlFor="crm-company">Empresa</label><select id="crm-company" name="company_id" required>{(companies ?? []).map((company) => <option key={company.id} value={company.id}>{company.name}</option>)}</select>
      <label htmlFor="crm-name">Nombre completo</label><input id="crm-name" name="full_name" minLength={2} maxLength={160} required/>
      <label htmlFor="crm-document-type">Tipo de documento</label><select id="crm-document-type" name="document_type"><option value="">Sin documento</option><option value="DNI">DNI</option><option value="RUC">RUC</option><option value="CE">Carné de extranjería</option><option value="PASSPORT">Pasaporte</option></select>
      <label htmlFor="crm-document">Número de documento</label><input id="crm-document" name="document_number" maxLength={40}/>
      <label htmlFor="crm-email">Correo</label><input id="crm-email" name="email" type="email" maxLength={254}/>
      <label htmlFor="crm-phone">Teléfono</label><input id="crm-phone" name="phone" type="tel" maxLength={32}/>
      <button type="submit">Crear prospecto</button></form></section>
      <section className="crm-panel"><h2>Prospectos</h2><form className="auth-form"><label htmlFor="filter-company">Empresa</label><select id="filter-company" name="empresa" defaultValue={company}><option value="">Todas</option>{companies?.map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}</select><label htmlFor="filter-stage">Etapa</label><select id="filter-stage" name="etapa" defaultValue={stage}><option value="">Todas</option>{Object.entries(stageNames).map(([value, label]) => <option key={value} value={value}>{label}</option>)}</select><button type="submit">Filtrar</button></form>{prospectError ? <p role="alert">No se pudieron consultar los prospectos.</p> : !prospects?.length ? <p className="empty-state">Todavía no hay prospectos en tu alcance.</p> : <div className="crm-list">{prospects.map((prospect) => { const person = Array.isArray(prospect.people) ? prospect.people[0] : prospect.people; const opportunity = Array.isArray(prospect.opportunities) ? prospect.opportunities[0] : prospect.opportunities; return <article className="crm-item" key={prospect.id}><div><h3><Link href={`/comercial/${prospect.id}`}>{person?.full_name ?? 'Persona'}</Link></h3><p>{person?.document_type && person.document_number ? `${person.document_type} · ${person.document_number}` : 'Sin documento'}</p><span className="status-tag">{stageNames[opportunity?.stage ?? prospect.status] ?? 'Nuevo'}</span></div>{opportunity && <form action={updateOpportunityStage} className="stage-form"><input type="hidden" name="opportunity_id" value={opportunity.id}/><label htmlFor={`stage-${opportunity.id}`}>Etapa</label><select id={`stage-${opportunity.id}`} name="stage" defaultValue={opportunity.stage}>{Object.entries(stageNames).map(([value, label]) => <option key={value} value={value}>{label}</option>)}</select><button className="secondary" type="submit">Guardar</button></form>}</article>; })}</div>}<nav aria-label="Paginación de prospectos">{page > 1 && <a href={pageUrl(page - 1)}>Anterior</a>} {(prospectRows?.length ?? 0) > pageSize && <a href={pageUrl(page + 1)}>Siguiente</a>}</nav></section>
    </div>
    <div className="crm-grid crm-secondary-grid"><section className="crm-panel"><h2>Campañas</h2><form action={createCampaign} className="auth-form"><label htmlFor="campaign-company">Empresa</label><select id="campaign-company" name="company_id" required>{(companies ?? []).map((company) => <option key={company.id} value={company.id}>{company.name}</option>)}</select><label htmlFor="campaign-name">Nombre</label><input id="campaign-name" name="campaign_name" minLength={2} maxLength={120} required/><label htmlFor="campaign-cost">Costo registrado</label><input id="campaign-cost" name="campaign_cost" type="number" min="0" step="0.01" defaultValue="0" required/><button type="submit">Crear campaña</button></form><div className="crm-list">{(campaigns ?? []).map((campaign) => <p className="campaign-row" key={campaign.id}><strong>{campaign.name}</strong><span>{campaign.currency_code} {Number(campaign.cost).toFixed(2)}</span></p>)}</div></section>
      <section className="crm-panel"><h2>Próximos seguimientos</h2><form action={createFollowUp} className="auth-form"><label htmlFor="task-prospect">Prospecto</label><select id="task-prospect" name="prospect_id" required>{(prospects ?? []).map((prospect) => { const person = Array.isArray(prospect.people) ? prospect.people[0] : prospect.people; return <option key={prospect.id} value={prospect.id}>{person?.full_name ?? 'Persona'}</option>; })}</select><label htmlFor="task-title">Acción</label><input id="task-title" name="task_title" minLength={2} maxLength={160} placeholder="Llamar para seguimiento" required/><label htmlFor="task-due">Fecha y hora</label><input id="task-due" name="due_at" type="datetime-local" required/><button type="submit">Programar acción</button></form><div className="crm-list">{(tasks ?? []).map((task) => <p className="campaign-row" key={task.id}><strong>{task.title}</strong><span>{new Date(task.due_at).toLocaleString('es-PE', { dateStyle: 'medium', timeStyle: 'short' })}</span></p>)}</div></section></div>
  </section>;
}
