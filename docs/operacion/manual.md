# Manual de operación del CRM Breicorp

## Entornos

- Desarrollo web: `npm run dev`.
- Verificación local de aplicación: `npm run lint`, `npm run typecheck`, `npm run test:unit`, `npm run build`.
- Supabase local: iniciar con `npm run db:start`, preparar variables de prueba con `npm run db:env` y ejecutar `npm run test:db` únicamente con autorización para la base local.
- E2E: `npm run test:e2e`. Playwright usa `127.0.0.1:3027` y el Chrome instalado en Windows, según `playwright.config.ts`.
- Stress local opcional: `npm run test:load:local` inserta y elimina 10 mil personas y 100 mil actividades ficticias y mide 50 sesiones concurrentes. Está limitado al contenedor local `supabase_db_crm-breicorp-local`.
- Restauración local: `npm run test:restore:local` crea una base y un bucket privados desechables con nombres aleatorios, verifica el respaldo/restauración y los elimina al terminar.

No copie archivos `.env*`, claves de servicio, tokens, respaldos ni datos personales a Git, logs, capturas o artefactos de CI. Las credenciales de prueba deben ser ficticias, estar separadas por rol y mantenerse en el almacén de secretos del entorno.

## Acceso y diagnóstico

1. Abra `/acceso` y compruebe que el servicio responde.
2. Si una cuenta interna solicita segundo factor, complete MFA con el autenticador vinculado. Las acciones privilegiadas de Capital requieren AAL2.
3. Si el navegador redirige repetidamente a acceso, vuelva a iniciar sesión y verifique que el reloj del equipo esté sincronizado.
4. Para errores de API, registre hora UTC, ruta, estado HTTP y `requestId` si está disponible. No registre cookies, tokens, contraseñas, documentos ni payloads financieros.
5. Compruebe `/api/health` para separar una caída de aplicación de un fallo de autenticación o base.

## Fallos operativos

- **Supabase local no inicia:** compruebe Docker y los puertos declarados en `supabase/config.toml`; no ejecute `db:reset` para intentar reparar un entorno con datos que deban conservarse.
- **Una consulta devuelve 401/403/404:** confirme sesión, rol y alcance de empresa/RUC. No cambie RLS para hacer desaparecer el error.
- **Una operación financiera queda en estado incierto:** no la repita manualmente. Busque la clave de idempotencia y el evento de auditoría antes de reintentar.
- **Exportación incompleta:** verifique filtros, permisos y respuesta de API; no envíe el archivo hasta reconciliar periodo y RUC.

## Seguridad del catálogo de Capital

El catálogo de oportunidades permanece deshabilitado de forma predeterminada. No habilite operaciones reales hasta que consten las condiciones de habilitación, las aprobaciones del propietario/contador y la revisión regulatoria aplicable. El estado técnico del módulo no equivale a autorización de lanzamiento.

## Publicación

La publicación requiere un candidato construido desde el commit revisado, variables por entorno, migraciones aprobadas, respaldo recuperable y aprobación explícita para el entorno destino. El paso a producción necesita autorización separada; este manual no certifica controles regulatorios ni aprobación contable.
