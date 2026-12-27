'use client';
import { useState, type FormEvent } from 'react';
import { useRouter } from 'next/navigation';
import Image from 'next/image';
import { createClient } from '@/lib/supabase/browser';

const rawSvgPrefix = 'data:image/svg+xml;utf-8,';

export function MfaEnrollment({ existingFactorId }: { existingFactorId?: string }) {
  const router = useRouter();
  const [factorId, setFactorId] = useState(existingFactorId ?? '');
  const [qr, setQr] = useState('');
  const [code, setCode] = useState('');
  const [error, setError] = useState('');
  const [done, setDone] = useState(false);

  async function enroll() {
    const supabase = createClient();
    const factors = await supabase.auth.mfa.listFactors();
    if (factors.error) return setError('No se pudo consultar la configuración MFA de la cuenta.');
    for (const factor of factors.data.all.filter((item) => item.status === 'unverified')) {
      const removed = await supabase.auth.mfa.unenroll({ factorId: factor.id });
      if (removed.error) return setError('No se pudo reiniciar un intento MFA pendiente.');
    }
    const result = await supabase.auth.mfa.enroll({ factorType: 'totp', friendlyName: 'Breicorp Authenticator' });
    if (result.error || !result.data) return setError('No se pudo iniciar la configuración MFA.');
    const qrCode = result.data.totp.qr_code.trim();
    // Supabase returns raw SVG. Encode its content for use as a data URL.
    setQr(qrCode.startsWith(`${rawSvgPrefix}<`)
      ? `data:image/svg+xml;charset=utf-8,${encodeURIComponent(qrCode.slice(rawSvgPrefix.length))}`
      : qrCode);
    setFactorId(result.data.id);
  }

  async function verify(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setError('');
    const supabase = createClient();
    const result = await supabase.auth.mfa.challengeAndVerify({ factorId, code: code.replace(/\s/g, '') });
    if (result.error) return setError('El código no es válido. Inténtalo de nuevo.');
    setDone(true); router.push('/inicio'); router.refresh();
  }

  return <section className="auth-panel"><p className="eyebrow">VERIFICACIÓN EN DOS PASOS</p><h1>Protege tu cuenta</h1><p className="description">Usa tu aplicación autenticadora para continuar.</p>
    {error && <p className="error" role="alert">{error}</p>}
    {!factorId && <button className="primary-button" onClick={enroll}>Configurar autenticador</button>}
    {qr && <><p className="auth-help">Escanea este código QR con tu aplicación autenticadora.</p><Image className="mfa-qr" src={qr} alt="Código QR para configurar autenticación de dos pasos" width={220} height={220} unoptimized/></>}
    {factorId && <form className="auth-form" onSubmit={verify}><label htmlFor="totp">Código de 6 dígitos</label><input id="totp" inputMode="numeric" autoComplete="one-time-code" pattern="[0-9]{6}" maxLength={6} value={code} onChange={(event) => setCode(event.target.value)} required/><button type="submit">Verificar y continuar</button></form>}
    {done && <p role="status">Verificación completada.</p>}
  </section>;
}
