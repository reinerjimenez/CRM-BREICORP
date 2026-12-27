import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { reviewPortalIdentity, reviewPortalRequest } from '@/modules/portal/actions';

type Row = Record<string, unknown>;

export default async function CapitalIdentityReview({ searchParams }: { searchParams: Promise<Record<string, string | string[] | undefined>> }) {
  const query = await searchParams;
  const supabase = await createClient();
  const [{ data: canReview }, { data: canManageCapital }, { data: identities }, { data: requests }, { data: people }] = await Promise.all([
    supabase.rpc('has_permission', { required_permission: 'identity.manage' }),
    supabase.rpc('has_permission', { required_permission: 'capital.manage' }),
    supabase.from('capital_portal_identities').select('user_id,requested_name,requested_roles,identity_status,review_note,created_at,capital_portal_identity_documents(category,document_id,documents(object_path))').order('created_at', { ascending: false }),
    supabase.rpc('has_permission', { required_permission: 'capital.manage' }).then(async ({ data }) => data ? supabase.from('capital_portal_requests').select('id,user_id,applicant_person_id,requested_principal,currency,property_address,registry_code,appraisal_value,appraisal_currency,appraisal_date,appraiser,status,review_note,created_at,capital_portal_request_documents(category,document_id,original_name,documents(object_path))').order('created_at', { ascending: false }) : { data: [] }),
    supabase.rpc('list_capital_identity_people'),
  ]);
  if (!canReview && !canManageCapital) redirect('/inicio');
  const peopleRows = (people ?? []) as { person_id: string; full_name: string; company_name: string }[];
  const identityRows = (identities ?? []) as unknown as Row[];
  const requestRows = (requests ?? []) as unknown as Row[];
  const signed = async (path: unknown) => typeof path === 'string' ? (await supabase.storage.from('private-documents').createSignedUrl(path, 60)).data?.signedUrl ?? null : null;
  return <section className="dashboard portal-review-dashboard"><p className="eyebrow">CAPITAL · CONTROL DE IDENTIDAD</p><h1>Revisiones del portal</h1><p className="description">Identidad, evidencias y solicitudes privadas. Verificar una identidad asocia un registro de persona; aprobar una solicitud solo la convierte en un expediente interno para evaluación.</p>
    {query.error && <p className="error" role="alert">No se pudo completar la acción. Revisa permisos, MFA y los datos del expediente.</p>}{(query.identidad || query.solicitud) && <p className="notice" role="status">La revisión se registró con auditoría.</p>}
    {canReview && <section className="crm-panel"><h2>Identidades por revisar</h2>{!identityRows.length ? <p className="empty-state">No hay perfiles registrados.</p> : <div className="saas-subscriptions">{await Promise.all(identityRows.map(async (identity) => {
      const docs = (identity.capital_portal_identity_documents ?? []) as Row[];
      const links = await Promise.all(docs.map(async (doc) => ({ category: doc.category, name: ((doc.documents as Row | null)?.object_path as string | undefined)?.split('/').pop() ?? 'Archivo privado', url: await signed((doc.documents as Row | null)?.object_path) })));
      return <article className="saas-subscription" key={String(identity.user_id)}><header><div><h3>{String(identity.requested_name)}</h3><p>{(identity.requested_roles as string[]).join(' · ')} · Cuenta {String(identity.user_id).slice(0,8)}</p></div><strong>{String(identity.identity_status)}</strong></header><div className="crm-list">{links.map((doc) => <p className="campaign-row" key={String(doc.category)}><strong>{String(doc.category)}</strong><span>{doc.url ? <a href={doc.url} target="_blank" rel="noreferrer">Abrir evidencia privada · {doc.name}</a> : 'Archivo no disponible'}</span></p>)}</div>{identity.identity_status === 'identity_review' && <form action={reviewPortalIdentity} className="auth-form finance-form"><input type="hidden" name="user_id" value={String(identity.user_id)}/><label htmlFor={`review-identity-${String(identity.user_id)}`}>Decisión</label><select id={`review-identity-${String(identity.user_id)}`} name="status"><option value="verified">Verificar identidad</option><option value="observed">Pedir correcciones</option><option value="suspended">Suspender acceso</option></select><label htmlFor={`person-${String(identity.user_id)}`}>Persona del CRM (requerida para verificar)</label><select id={`person-${String(identity.user_id)}`} name="person_id" defaultValue=""><option value="">Seleccionar persona</option>{peopleRows.map((person) => <option key={person.person_id} value={person.person_id}>{person.full_name} · {person.company_name}</option>)}</select><label htmlFor={`note-${String(identity.user_id)}`}>Nota de revisión</label><textarea id={`note-${String(identity.user_id)}`} name="note" maxLength={1000}/><button>Guardar revisión independiente</button></form>}</article>;
    }))}</div>}</section>}
    {canManageCapital && <section className="crm-panel"><h2>Solicitudes de crédito del portal</h2>{!requestRows.length ? <p className="empty-state">No hay solicitudes.</p> : <div className="saas-subscriptions">{await Promise.all(requestRows.map(async (request) => {
      const docs = (request.capital_portal_request_documents ?? []) as Row[];
      const links = await Promise.all(docs.map(async (doc) => ({ category: doc.category, name: doc.original_name, url: await signed((doc.documents as Row | null)?.object_path) })));
      return <article className="saas-subscription" key={String(request.id)}><header><div><h3>{Number(request.requested_principal).toLocaleString('es-PE')} {String(request.currency)} · {String(request.property_address)}</h3><p>Partida {String(request.registry_code)} · Tasación {Number(request.appraisal_value).toLocaleString('es-PE')} {String(request.appraisal_currency)}</p></div><strong>{String(request.status)}</strong></header><div className="crm-list">{links.map((doc) => <p className="campaign-row" key={String(doc.category)}><strong>{String(doc.category)}</strong><span>{doc.url ? <a href={doc.url} target="_blank" rel="noreferrer">{String(doc.name)}</a> : 'Archivo no disponible'}</span></p>)}</div>{['submitted','observed'].includes(String(request.status)) && <form action={reviewPortalRequest} className="auth-form finance-form"><input type="hidden" name="request_id" value={String(request.id)}/><label htmlFor={`request-status-${String(request.id)}`}>Decisión</label><select id={`request-status-${String(request.id)}`} name="status"><option value="approved">Aprobar para evaluación interna</option><option value="observed">Pedir correcciones</option><option value="rejected">Rechazar</option></select><label htmlFor={`request-note-${String(request.id)}`}>Nota</label><textarea id={`request-note-${String(request.id)}`} name="note" maxLength={1000}/><button>Registrar decisión</button></form>}</article>;
    }))}</div>}</section>}
  </section>;
}
