# Epic 02 — CRM comercial y marketing

Este epic entrega los flujos de crm comercial y marketing verificables.

| Artículo | Valor |
| --- | --- |
| Epic | 02-comercial |
| Tareas | E2-T1 |
| Depende de | 01-base |
| Desbloquea | 03-contabilidad, 04-capital, 05-servicios |

## Stack

Next.js App Router · TypeScript · React · Tailwind y componentes shadcn/ui · PostgreSQL/Supabase Auth y Storage · Vercel. Node 26.x; npm y versiones exactas del manifest emitido. Comandos: npm run dev, npm run lint, npm run typecheck, npm run test:unit -- <archivo>, npm run db:start, npm run db:env, npm run db:reset, npm run test:db, npm run test:e2e. Los comandos de BD se ejecutan exclusivamente con autorización para el entorno local de prueba. Datos de prueba ficticios; no usar un proyecto real.

## Directorios y datos

- supabase/migrations/20261225103000_crm_directory_leads_marketing.sql
- src/modules/crm/**
- src/app/(internal)/comercial/**
- tests/integration/crm.test.ts
- supabase/tests/0003-crm.test.sql

## Convenciones y contratos compartidos

Cada registro de gestión posee ámbito de empresa, cada registro contable posee RUC/contribuyente y cada recurso de Capital posee relación con la persona/participación. API interna con JSON de éxito {data} y error {error:{code,message,requestId}}, filtro/paginación en servidor, 401 anónimo, 403 acción denegada, 404 recurso ajeno, 409 conflicto y 422 validación. Importes exactos en céntimos o numeric; contratos versionados; fechas Lima y auditoría UTC. Validar en servidor y RLS, archivos privados. Los movimientos confirmados usan transacción, clave de idempotencia y reverso trazable. Los módulos se conectan por eventos o servicios de dominio con referencia única.

## Tareas

### `E2-T1` — Directorio, prospectos y marketing

Sprint 2; paso 4. Depende de E1-T3.

**Do**

Directorios comunes con relación y autorización específica. Prospectos, oportunidades (nuevo/contactado/calificado/propuesta/ganado/perdido/cancelado), campaña/costo, actividades, tareas y próximas acciones con historial. UI de listas paginadas, filtros, altas manuales y detalle; conversión crea relación contractual sin duplicar cliente.

Archivos: `supabase/migrations/20261225103000_crm_directory_leads_marketing.sql`, `src/modules/crm/**`, `src/app/(internal)/comercial/**`, `tests/integration/crm.test.ts`, `supabase/tests/0003-crm.test.sql`.

**Done when**
- [ ] CUANDO un usuario autorizado crea prospecto, EL SISTEMA DEBERÁ vincular la persona, empresa y responsable y prevenir duplicado por documento normalizado.
- [ ] CUANDO se cierra oportunidad como ganada, EL SISTEMA DEBERÁ conservar campaña, actividades, responsable y relación con la contratación; un usuario no asignado no obtiene los datos.

**Verify**

```powershell
npm run db:reset
npm run test:db
npm run test:unit -- tests/integration/crm.test.ts
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-04-crm` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

## Aceptación del epic

Todas las tareas de este epic están verificadas. Ejecutar las comprobaciones relevantes de regresión y revisar el acceso y la trazabilidad. Actualizar tasks.json solo con resultados reales. Las aprobaciones regulatorias, los datos reales y el despliegue autorizado son actividades de lanzamiento.


