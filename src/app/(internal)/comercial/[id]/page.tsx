import Link from 'next/link';
import { notFound } from 'next/navigation';
import { z } from 'zod';
import { createClient } from '@/lib/supabase/server';

const pageSize = 25;
const limaDate = new Intl.DateTimeFormat('es-PE', {
  timeZone: 'America/Lima', dateStyle: 'medium', timeStyle: 'short',
});

export default async function ProspectDetail({ params, searchParams }: {
  params: Promise<{ id: string }>;
  searchParams: Promise<{ pagina?: string }>;
}) {
  const { id } = await params;
  if (!z.uuid().safeParse(id).success) notFound();
  const { pagina } = await searchParams;
  const page = pagina && /^[1-9]\d{0,3}$/.test(pagina) ? Number(pagina) : 1;
  const supabase = await createClient();
  const { data: prospect, error } = await supabase.from('prospects')
    .select('id, source, created_at, people(full_name, document_type, document_number, contact_points(kind, value)), campaigns(name), contracts(id, status)')
    .eq('id', id).maybeSingle();
  if (error) throw new Error('No se pudo consultar el prospecto.');
  if (!prospect) notFound();

  const first = (page - 1) * pageSize;
  const { data: history, error: historyError } = await supabase.from('activities')
    .select('id, summary, occurred_at').eq('prospect_id', id)
    .order('occurred_at', { ascending: false }).order('id', { ascending: false })
    .range(first, first + pageSize);
  const person = Array.isArray(prospect.people) ? prospect.people[0] : prospect.people;
  const campaign = Array.isArray(prospect.campaigns) ? prospect.campaigns[0] : prospect.campaigns;
  return <section className="dashboard">
    <Link href="/comercial">Volver a Comercial</Link>
    <h1>{person?.full_name ?? 'Prospecto'}</h1>
    <dl>
      <dt>Documento</dt><dd>{person?.document_number ? [person.document_type, person.document_number].join(' ') : 'Sin documento'}</dd>
      <dt>Campaña</dt><dd>{campaign?.name ?? 'Sin campaña visible'}</dd>
      <dt>Alta</dt><dd>{limaDate.format(new Date(prospect.created_at))}</dd>
      {person?.contact_points?.map((contact) => <div key={contact.kind + contact.value}>
        <dt>{contact.kind === 'email' ? 'Correo' : 'Teléfono'}</dt><dd>{contact.value}</dd>
      </div>)}
    </dl>
    <section className="crm-panel">
      <h2>Historial</h2>
      {historyError ? <p role="alert">No se pudo consultar el historial.</p> :
        history?.length ? <ul>{history.slice(0, pageSize).map((activity) => <li key={activity.id}>
          <time dateTime={activity.occurred_at}>{limaDate.format(new Date(activity.occurred_at))}</time> · {activity.summary}
        </li>)}</ul> : <p>No hay actividades visibles en esta página.</p>}
      <nav aria-label="Paginación del historial">
        {page > 1 && <Link href={`?pagina=${page - 1}`}>Anterior</Link>}
        {' '}
        {(history?.length ?? 0) > pageSize && <Link href={`?pagina=${page + 1}`}>Siguiente</Link>}
      </nav>
    </section>
  </section>;
}
