# Epic 01 — Fundamentos, identidad y seguridad

Este epic entrega los flujos de fundamentos, identidad y seguridad verificables.

| Artículo | Valor |
| --- | --- |
| Epic | 01-base |
| Tareas | E1-T1, E1-T2, E1-T3 |
| Depende de | Ninguno |
| Desbloquea | 02-comercial, 04-capital, 06-portal |

## Stack

Next.js App Router · TypeScript · React · Tailwind y componentes shadcn/ui · PostgreSQL/Supabase Auth y Storage · Vercel. Node 26.x; npm y versiones exactas del manifest emitido. Comandos: npm run dev, npm run lint, npm run typecheck, npm run test:unit -- <archivo>, npm run db:start, npm run db:env, npm run db:reset, npm run test:db, npm run test:e2e. Los comandos de BD se ejecutan exclusivamente con autorización para el entorno local de prueba. Datos de prueba ficticios; no usar un proyecto real.

## Directorios y datos

- src/app/layout.tsx
- src/app/page.tsx
- src/app/globals.css
- src/app/api/health/route.ts
- tests/unit/health.test.ts
- supabase/migrations/20261224203041_foundation_companies_departments.sql
- supabase/tests/001-foundation.test.sql
- supabase/migrations/202612220002_identity.sql
- supabase/tests/002-authz.test.sql
- src/modules/identity/**
- src/modules/documents/**
- src/app/api/documents/[id]/route.ts
- src/app/(auth)/**
- src/app/(internal)/layout.tsx
- src/app/(portal)/layout.tsx
- src/lib/supabase/**
- src/proxy.ts
- tests/integration/identity.test.ts

## Convenciones y contratos compartidos

Cada registro de gestión posee ámbito de empresa, cada registro contable posee RUC/contribuyente y cada recurso de Capital posee relación con la persona/participación. API interna con JSON de éxito {data} y error {error:{code,message,requestId}}, filtro/paginación en servidor, 401 anónimo, 403 acción denegada, 404 recurso ajeno, 409 conflicto y 422 validación. Importes exactos en céntimos o numeric; contratos versionados; fechas Lima y auditoría UTC. Validar en servidor y RLS, archivos privados. Los movimientos confirmados usan transacción, clave de idempotencia y reverso trazable. Los módulos se conectan por eventos o servicios de dominio con referencia única.

## Tareas

### `E1-T1` — Preparar aplicación web y healthcheck

Sprint 1; paso 1. Depende de ninguna tarea.

**Do**

Crear App Router con página corporativa simple, estilos Tailwind, healthcheck sin datos/servicios privados, layout en español. El healthcheck devuelve JSON estable. No acceder a Supabase en el arranque. Implementar test que invoca el GET y comprueba estado y cuerpo.

Archivos: `src/app/layout.tsx`, `src/app/page.tsx`, `src/app/globals.css`, `src/app/api/health/route.ts`, `tests/unit/health.test.ts`.

**Done when**
- [ ] CUANDO se consulta GET /api/health sin sesión, EL SISTEMA DEBERÁ devolver HTTP 200 y {"status":"ok"}.
- [ ] CUANDO se compila una instalación limpia, EL SISTEMA DEBERÁ generar .next sin error de tipo ni lint.
- [ ] CUANDO se envía POST a /api/health, EL SISTEMA DEBERÁ responder HTTP 405.

**Verify**

```powershell
npm run lint
npm run typecheck
npm run test:unit -- tests/unit/health.test.ts
npm run build
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-01-base` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

### `E1-T2` — Crear empresas y áreas en PostgreSQL

Sprint 1; paso 2. Depende de E1-T1.

**Do**

Primera migración crea companies y departments, sin tarifas ni datos de producción. UUID gen_random_uuid(), código y nombre requeridos, RUC/identificador fiscal único cuando exista, estados active/archived, moneda PEN, timestamps UTC y FK company_id. RLS activado y grants de rol sin acceso anónimo. Pruebas pgTAP con BEGIN/ROLLBACK, plan, FK y RLS. Usar exclusivamente local de prueba.

Archivos: `supabase/migrations/20261224203041_foundation_companies_departments.sql`, `supabase/tests/001-foundation.test.sql`.

**Done when**
- [ ] CUANDO se aplica la primera migración, EL SISTEMA DEBERÁ crear companies y departments con PK UUID y FK de empresa, habilitando RLS.
- [ ] CUANDO se inserta un departamento sin empresa existente, EL SISTEMA DEBERÁ rechazar la FK; las tablas de prueba no permiten consulta anónima.

**Verify**

```powershell
npm run db:start
npm run db:env
npm run db:reset
npm run test:db
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-02-db-foundation` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

### `E1-T3` — Identidad, permisos, auditoría y archivos

Sprint 1; paso 3. Depende de E1-T2.

**Do**

Supabase SSR por petición, OTP externo, password interno, MFA privilegiado. Roles dinámicos, perfiles y asignaciones por empresa/área/RUC/recurso, cuenta activa, RLS. Implementar documentos privados con comprobación de acceso y vínculo; auditoría de solo adición. Administrador invita/activa asesores; nadie se autoasigna rol. Usar pruebas negativas de rol, relación y documentos.

Archivos: `supabase/migrations/20261225100000_identity_access_documents.sql`, `supabase/tests/002-authz.test.sql`, `src/modules/identity/**`, `src/modules/documents/**`, `src/app/api/documents/[id]/route.ts`, `src/app/(auth)/**`, `src/app/(internal)/layout.tsx`, `src/app/(portal)/layout.tsx`, `src/lib/supabase/**`, `src/proxy.ts`, `tests/integration/identity.test.ts`.

**Done when**
- [ ] CUANDO se registra una cuenta Capital, EL SISTEMA DEBERÁ verificar contacto y mantenerla sin vinculación a expedientes preexistentes.
- [ ] CUANDO un usuario intenta acceso directo a otra empresa, RUC o relación, EL SISTEMA DEBERÁ denegarlo; un propietario autorizado puede consultar ambas empresas.
- [ ] CUANDO se revoca un usuario o se modifica un permiso sensible, EL SISTEMA DEBERÁ bloquear el acceso y registrar un evento de auditoría.

**Verify**

```powershell
npm run db:reset
npm run test:db
npm run test:unit -- tests/integration/identity.test.ts
npm run build
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-03-identity` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

## Aceptación del epic

Todas las tareas de este epic están verificadas. Ejecutar las comprobaciones relevantes de regresión y revisar el acceso y la trazabilidad. Actualizar tasks.json solo con resultados reales. Las aprobaciones regulatorias, los datos reales y el despliegue autorizado son actividades de lanzamiento.



Para E1-T2, usar la firma pgTAP has_table(schema, table, description) y comprobar también que anon carece de SELECT en ambas tablas. La prueba técnica de Sprint 0 pasó 7 aserciones con esa firma.
