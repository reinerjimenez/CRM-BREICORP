import { spawn } from 'node:child_process';
import { performance } from 'node:perf_hooks';
import { randomUUID } from 'node:crypto';
import { existsSync } from 'node:fs';
import { createClient } from '@supabase/supabase-js';

if (!process.argv.includes('--confirm-local-fictitious')) {
  throw new Error('Run only with --confirm-local-fictitious against the isolated Supabase local project.');
}

const container = 'supabase_db_crm-breicorp-local';
const marker = `E7-T2-LOAD-${new Date().toISOString().replace(/[-:.TZ]/g, '')}-`;
const company = 'a0000000-0000-4000-8000-000000000001';
if (existsSync('.env.test.local')) process.loadEnvFile('.env.test.local');
const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
const key = process.env.SUPABASE_SECRET_KEY;
if (!url || !key || !['127.0.0.1', 'localhost'].includes(new URL(url).hostname)) {
  throw new Error('Local Supabase URL and service key are required. Run npm run db:env first; remote targets are refused.');
}
const supabase = createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } });

function psql(sql) {
  return new Promise((resolve, reject) => {
    const child = spawn('docker', [
      'exec', '-i', container, 'psql', '-v', 'ON_ERROR_STOP=1', '-A', '-t', '-U', 'postgres', '-d', 'postgres',
    ]);
    let stdout = '';
    let stderr = '';
    child.stdout.setEncoding('utf8').on('data', (chunk) => { stdout += chunk; });
    child.stderr.setEncoding('utf8').on('data', (chunk) => { stderr += chunk; });
    child.on('error', reject);
    child.on('close', (code) => resolve({ code, stdout: stdout.trim(), stderr }));
    child.stdin.end(sql);
  });
}

function cleanupSql() {
  return `
delete from public.activities where summary like '${marker}%';
delete from public.prospects where person_id in (select id from public.people where full_name like '${marker}%');
delete from public.people where full_name like '${marker}%';
`;
}

function assertOk(result, action) {
  if (result.code !== 0) throw new Error(`${action} failed: ${result.stderr}`);
}

async function fixture(actorId) {
  const result = await psql(`
do $$ begin
  if not exists (select 1 from public.companies where id='${company}') then raise exception 'expected local fixture company missing'; end if;
  if not exists (select 1 from public.profiles where id='${actorId}') then raise exception 'temporary local fixture actor missing'; end if;
end $$;
with actor as (select '${actorId}'::uuid as id),
people as (
  insert into public.people(company_id,full_name,created_by)
  select '${company}', '${marker}' || n::text, actor.id
  from generate_series(1,10000) n cross join actor
  returning id, created_by
)
insert into public.prospects(company_id,person_id,owner_id,source)
select '${company}', id, created_by, 'e7_t2_load_test' from people;
with p as (
  select id, row_number() over(order by id) as rn
  from public.prospects where source='e7_t2_load_test'
    and person_id in (select id from public.people where full_name like '${marker}%')
)
insert into public.activities(company_id,prospect_id,actor_id,kind,summary)
select '${company}', p.id, '${actorId}'::uuid, 'note', '${marker}' || n::text
from generate_series(1,100000) n
join p on p.rn=((n - 1) % 10000) + 1
;
analyze public.people, public.prospects, public.activities;
select (select count(*) from public.people where full_name like '${marker}%') || ':' ||
       (select count(*) from public.activities where summary like '${marker}%');
`);
  assertOk(result, 'fixture insert');
  if (!result.stdout.includes('10000:100000')) throw new Error(`fixture counts mismatch: ${result.stdout}`);
}

async function concurrentReads() {
  const durations = [];
  const outcomes = await Promise.all(Array.from({ length: 50 }, async () => {
    const started = performance.now();
    const result = await psql(`
select count(*) from public.activities a
join public.prospects p on p.id=a.prospect_id
where p.company_id='${company}' and p.source='e7_t2_load_test'
  and p.created_at >= now() - interval '1 hour';
`);
    const elapsed = performance.now() - started;
    durations.push(elapsed);
    return result.code === 0 && result.stdout === '100000';
  }));
  const succeeded = outcomes.filter(Boolean).length;
  if (succeeded !== 50) throw new Error(`Concurrent read check failed: ${succeeded}/50 sessions completed.`);
  durations.sort((a, b) => a - b);
  console.log(JSON.stringify({ marker, people: 10000, records: 100000, concurrentSessions: 50, p50Ms: Math.round(durations[24]), p95Ms: Math.round(durations[47]), maxMs: Math.round(durations[49]) }));
}

let fixtureCreated = false;
let actorId;
try {
  assertOk(await psql('select 1;'), 'local connection');
  const created = await supabase.auth.admin.createUser({
    email: `e7-load-${randomUUID()}@example.test`,
    password: randomUUID(),
    email_confirm: true,
    user_metadata: { display_name: 'Fixture ficticio E7-T2' },
  });
  if (created.error || !created.data.user) throw new Error(`Could not create temporary local fixture actor: ${created.error?.message ?? 'unknown error'}`);
  actorId = created.data.user.id;
  fixtureCreated = true;
  await fixture(actorId);
  await concurrentReads();
} finally {
  if (fixtureCreated) assertOk(await psql(cleanupSql()), 'fixture cleanup');
  if (actorId) {
    const removed = await supabase.auth.admin.deleteUser(actorId);
    if (removed.error) throw new Error(`Could not remove temporary local fixture actor: ${removed.error.message}`);
  }
}
