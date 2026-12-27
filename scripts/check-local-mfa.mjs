import { readFileSync } from 'node:fs';
import { createClient } from '@supabase/supabase-js';

const config = Object.fromEntries(readFileSync('.env.local', 'utf8').split(/\r?\n/).map((line) => line.match(/^([^=]+)=(.*)$/)).filter(Boolean).map(([, name, value]) => [name, value]));
const url = config.NEXT_PUBLIC_SUPABASE_URL;
const key = config.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;
const password = process.env.LOCAL_ADMIN_PASSWORD;
if (!url || !key || !password || !['127.0.0.1', 'localhost'].includes(new URL(url).hostname)) throw new Error('Se requieren credenciales locales válidas.');

const supabase = createClient(url, key, { auth: { autoRefreshToken: false, persistSession: false } });
const { error: loginError } = await supabase.auth.signInWithPassword({ email: 'superadmin@breicorp.local', password });
if (loginError) throw new Error(`Inicio local falló (${loginError.code ?? 'auth'}).`);
const pending = await supabase.auth.mfa.listFactors();
if (pending.error) throw new Error(`Consulta de factores falló (${pending.error.code ?? 'mfa'}).`);
for (const factor of pending.data.all.filter((item) => item.status === 'unverified')) await supabase.auth.mfa.unenroll({ factorId: factor.id });
const enrolled = await supabase.auth.mfa.enroll({ factorType: 'totp', friendlyName: 'Breicorp local smoke test' });
if (enrolled.error || !enrolled.data) throw new Error(`Alta TOTP falló (${enrolled.error?.code ?? 'mfa'}).`);
const { error: cleanupError } = await supabase.auth.mfa.unenroll({ factorId: enrolled.data.id });
if (cleanupError) throw new Error(`Limpieza del factor de prueba falló (${cleanupError.code ?? 'mfa'}).`);
await supabase.auth.signOut();
console.log('MFA local: inicio, consulta, alta TOTP y limpieza correctos.');
