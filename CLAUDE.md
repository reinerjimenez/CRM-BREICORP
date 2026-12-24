# CRM Breicorp

Aplicación web corporativa (Next.js/TypeScript, Supabase, Vercel), para gestión interna, contabilidad multi-RUC y portal hipotecario de Breicorp Capital. Consulta AGENTS.md y el paquete de The Architect en blueprints/crm-breicorp. El código se desarrolla por tareas E{epic}-T{n}, con criterios observables y verificaciones.

## Comandos
- npm install --no-audit --no-fund
- npm run dev -- --hostname 127.0.0.1 --port 3010
- npm run lint
- npm run typecheck
- npm run test:unit
- npm run build
- npm run test:e2e
- npm run db:start / npm run db:reset / npm run test:db (solo entorno local autorizado)

## Reglas
Se aplican las instrucciones globales del usuario: no instalar ni escribir en bases o realizar acciones irreversibles sin la autorización específica requerida. La base real y el despliegue no forman parte de verificaciones locales. Los documentos son privados; los accesos se limitan a empresa, RUC, área y relación de Capital. No almacenar secretos en repositorio ni logs. Mantener tarifas y políticas versionadas y cálculos monetarios exactos.

La separación de recursos propios, fondos de terceros, derechos de inversionistas y anticipos es esencial. No se publica una oportunidad sin revisión y aprobación y sin habilitación del módulo conforme a la validación regulatoria. Reportes fiscales y archivos se preparan para revisión y presentación manual.

## Flujo
1. Leer epic y tarea pendiente.
2. Revisar requisitos/archivos; usar las herramientas de desarrollo aprobadas.
3. Implementar el cambio de forma incremental y verificar criterios y regresiones.
4. Registrar resultados, actualizar tareas/estado y etiquetar el checkpoint autorizado.
5. El lanzamiento se realiza con All Deploy en un entorno de prueba, seguido de la autorización correspondiente.
