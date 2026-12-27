import { createHash, randomUUID } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { readFile, rm, writeFile } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { createClient } from '@supabase/supabase-js';

if (!process.argv.includes('--confirm-local-fictitious')) {
  throw new Error('Run only with --confirm-local-fictitious against the isolated Supabase local project.');
}
if (process.env.NODE_ENV === 'production') throw new Error('Restore verification is disabled in production.');
if (await fileExists('.env.test.local')) process.loadEnvFile('.env.test.local');

const container = 'supabase_db_crm-breicorp-local';
const instance = randomUUID().replaceAll('-', '').slice(0, 12);
const database = `e7_restore_${instance}`;
const bucket = `e7restore${instance}`;
const objectPath = 'fixture.bin';
const dumpPath = path.join(os.tmpdir(), `${database}.dump`);
const containerDumpPath = `/tmp/${database}.dump`;
const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
const key = process.env.SUPABASE_SECRET_KEY;
if (!url || !key || !['127.0.0.1', 'localhost'].includes(new URL(url).hostname)) {
  throw new Error('Local Supabase URL and its local-only service key are required; no remote target is allowed.');
}

const supabase = createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } });
const payload = Buffer.from(`Fictitious E7-T2 restore probe ${instance}\n`, 'utf8');
const checksum = (value) => createHash('sha256').update(value).digest('hex');
const expectedChecksum = checksum(payload);
const sql = (statement) => execFileSync('docker', [
  'exec', '-i', container, 'psql', '-v', 'ON_ERROR_STOP=1', '-U', 'postgres', '-d', 'postgres', '-c', statement,
], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });
const db = (executable, args) => execFileSync('docker', ['exec', container, executable, ...args], {
  encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'],
});

async function fileExists(file) {
  try { await readFile(file); return true; } catch { return false; }
}

let bucketCreated = false;
let databaseCreated = false;
try {
  sql(`create database ${database}`);
  databaseCreated = true;
  db('psql', ['-v', 'ON_ERROR_STOP=1', '-U', 'postgres', '-d', database, '-c',
    "create table public.restore_probe (id integer primary key, value text not null); insert into public.restore_probe values (1, 'before-backup'); create table public.restore_ledger_probe (entry text primary key, debit integer not null, credit integer not null); insert into public.restore_ledger_probe values ('debit',100,0),('credit',0,100);"]);

  execFileSync('docker', ['exec', container, 'pg_dump', '-Fc', '-U', 'postgres', '-d', database, '-f', containerDumpPath], { stdio: 'pipe' });
  execFileSync('docker', ['cp', `${container}:${containerDumpPath}`, dumpPath], { stdio: 'pipe' });
  const backupDigest = checksum(await readFile(dumpPath));
  if (backupDigest.length !== 64) throw new Error('Database backup checksum could not be computed.');

  db('psql', ['-v', 'ON_ERROR_STOP=1', '-U', 'postgres', '-d', database, '-c',
    "update public.restore_probe set value='changed-after-backup' where id=1"]);
  execFileSync('docker', ['cp', dumpPath, `${container}:${containerDumpPath}`], { stdio: 'pipe' });
  execFileSync('docker', ['exec', container, 'pg_restore', '--clean', '--if-exists', '--no-owner', '-U', 'postgres', '-d', database, containerDumpPath], { stdio: 'pipe' });
  const restored = db('psql', ['-v', 'ON_ERROR_STOP=1', '-A', '-t', '-U', 'postgres', '-d', database, '-c',
    "select id || '|' || value from public.restore_probe; select sum(debit) || '|' || sum(credit) from public.restore_ledger_probe"]);
  if (restored.trim() !== '1|before-backup\n100|100') throw new Error('Restored database probe or fictional debit/credit reconciliation did not match.');

  const created = await supabase.storage.createBucket(bucket, { public: false });
  if (created.error) throw new Error(`Could not create local private restore bucket: ${created.error.message}`);
  bucketCreated = true;
  const uploaded = await supabase.storage.from(bucket).upload(objectPath, payload, { contentType: 'application/octet-stream' });
  if (uploaded.error) throw new Error(`Could not upload local storage probe: ${uploaded.error.message}`);
  const downloaded = await supabase.storage.from(bucket).download(objectPath);
  if (downloaded.error) throw new Error(`Could not read local storage probe: ${downloaded.error.message}`);
  const storageBackup = Buffer.from(await downloaded.data.arrayBuffer());
  if (checksum(storageBackup) !== expectedChecksum) throw new Error('Storage backup checksum does not match the fixture.');
  const removed = await supabase.storage.from(bucket).remove([objectPath]);
  if (removed.error) throw new Error(`Could not remove the temporary local storage probe: ${removed.error.message}`);
  const restoredObject = await supabase.storage.from(bucket).upload(objectPath, storageBackup, { contentType: 'application/octet-stream' });
  if (restoredObject.error) throw new Error(`Could not restore the local storage probe: ${restoredObject.error.message}`);
  const verified = await supabase.storage.from(bucket).download(objectPath);
  if (verified.error || checksum(Buffer.from(await verified.data.arrayBuffer())) !== expectedChecksum) {
    throw new Error('Restored storage object checksum did not match.');
  }
  console.log(JSON.stringify({ databaseRestore: 'passed', privateStorageRestore: 'passed', databaseBackupSha256: backupDigest, objectSha256: expectedChecksum, target: 'supabase local only' }));
} finally {
  if (bucketCreated) {
    const empty = await supabase.storage.emptyBucket(bucket);
    if (empty.error) throw new Error(`Could not empty the temporary local restore bucket: ${empty.error.message}`);
    const removed = await supabase.storage.deleteBucket(bucket);
    if (removed.error) throw new Error(`Could not delete the temporary local restore bucket: ${removed.error.message}`);
  }
  if (databaseCreated) sql(`drop database if exists ${database}`);
  await rm(dumpPath, { force: true });
  try { execFileSync('docker', ['exec', container, 'rm', '-f', containerDumpPath], { stdio: 'ignore' }); } catch {}
}
