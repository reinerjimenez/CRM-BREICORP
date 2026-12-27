import { signIn } from '@/modules/identity/actions';
import Link from 'next/link';

export default async function AccessPage({ searchParams }: { searchParams: Promise<Record<string, string | string[] | undefined>> }) {
  const query = await searchParams;
  return <main className="auth-page"><section className="auth-panel" aria-labelledby="access-title">
    <Link className="brand" href="/">BREICORP</Link><p className="eyebrow">ACCESO SEGURO</p><h1 id="access-title">Tu espacio de trabajo</h1>
    <p className="description">Accede a tus operaciones y documentos autorizados.</p>
    {query.enviado && <p className="notice" role="status">Revisa tu correo para verificar el contacto y continuar.</p>}
    {query.error && <p className="error" role="alert">No se pudo completar el acceso. Revisa los datos e inténtalo de nuevo.</p>}
    <form action={signIn} className="auth-form">
      <label htmlFor="email">Correo electrónico</label><input id="email" name="email" type="email" autoComplete="email" required maxLength={254}/>
      <label htmlFor="password">Contraseña <span>(personal interno)</span></label><input id="password" name="password" type="password" autoComplete="current-password" minLength={8} maxLength={128}/>
      <button name="mode" value="internal" type="submit">Ingresar al CRM</button>
      <button className="secondary" name="mode" value="capital" type="submit">Recibir código para Capital</button>
    </form>
    <p className="auth-help">El equipo ingresa con credenciales asignadas. Capital verifica el correo con un código de un solo uso.</p>
  </section></main>;
}
