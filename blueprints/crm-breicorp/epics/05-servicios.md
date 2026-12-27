# Epic 05 — SaaS, desarrollo y servicios profesionales

Este epic entrega los flujos de saas, desarrollo y servicios profesionales verificables.

| Artículo | Valor |
| --- | --- |
| Epic | 05-servicios |
| Tareas | E5-T1, E5-T2 |
| Depende de | 02-comercial, 03-contabilidad |
| Desbloquea | 07-cierre |

## Stack

Next.js App Router · TypeScript · React · Tailwind y componentes shadcn/ui · PostgreSQL/Supabase Auth y Storage · Vercel. Node 26.x; npm y versiones exactas del manifest emitido. Comandos: npm run dev, npm run lint, npm run typecheck, npm run test:unit -- <archivo>, npm run db:start, npm run db:env, npm run db:reset, npm run test:db, npm run test:e2e. Los comandos de BD se ejecutan exclusivamente con autorización para el entorno local de prueba. Datos de prueba ficticios; no usar un proyecto real.

## Directorios y datos

- supabase/migrations/202612220011_saas.sql
- src/modules/saas/**
- src/app/(internal)/saas/**
- tests/integration/saas.test.ts
- supabase/tests/0011-saas.test.sql
- src/modules/services/**
- src/app/(internal)/proyectos/**
- src/app/(internal)/servicios/**
- tests/integration/projects-services.test.ts
- supabase/tests/0016-projects-services.test.sql

## Convenciones y contratos compartidos

Cada registro de gestión posee ámbito de empresa, cada registro contable posee RUC/contribuyente y cada recurso de Capital posee relación con la persona/participación. API interna con JSON de éxito {data} y error {error:{code,message,requestId}}, filtro/paginación en servidor, 401 anónimo, 403 acción denegada, 404 recurso ajeno, 409 conflicto y 422 validación. Importes exactos en céntimos o numeric; contratos versionados; fechas Lima y auditoría UTC. Validar en servidor y RLS, archivos privados. Los movimientos confirmados usan transacción, clave de idempotencia y reverso trazable. Los módulos se conectan por eventos o servicios de dominio con referencia única.

## Tareas

### `E5-T1` — Gestionar SaaS, renovaciones y soporte

Sprint 10; paso 12. Depende de E2-T1, E3-T2.

**Do**

Catálogo de planes administrable, contratos/renovaciones, estado administrativo, pagos y obligaciones, tickets de soporte y reporte de clientes activos. Sin integración automática con SaaS, todos los clientes Breicorp gestionados internamente. Vincular hechos contables y conservar historial.

Archivos: `supabase/migrations/20261226006000_saas_subscriptions_support.sql`, `supabase/migrations/20261226006100_saas_customer_person_fix.sql`, `src/modules/saas/**`, `src/app/(internal)/saas/**`, `tests/integration/saas.test.ts`, `supabase/tests/0015-saas.test.sql`.

**Done when**
- [x] CUANDO se formaliza o renueva una suscripción, EL SISTEMA DEBERÁ guardar plan y condiciones, fechas, obligación y pagos vinculados.
- [x] CUANDO se registra soporte o vencimiento, EL SISTEMA DEBERÁ asociar estado, responsable e historial al servicio sin modificar automáticamente el SaaS existente.

**Verify**

```powershell
npm run test:db
npm run test:unit -- tests/integration/saas.test.ts
npm run typecheck
npm run lint
npm run build
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-12-saas` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

### `E5-T2` — Proyectos digitales y servicios profesionales

Sprint 11; paso 13. Depende de E2-T1, E3-T2.

**Do**

Proyectos digitales: cotización, aprobación, contrato, tareas, hitos ponderables, entregables, estados, cambios de alcance y cobros. Servicios profesionales: catálogo, solicitud, diagnóstico, propuesta, contratación, ejecución, seguimiento y cierre; cobranza única/recurrente/hitos. Clientes sin portal, permisos por área.

Archivos: `supabase/migrations/20261226006200_projects_services.sql`, `src/modules/services/**`, `src/app/(internal)/proyectos/**`, `src/app/(internal)/servicios/**`, `tests/integration/projects-services.test.ts`, `supabase/tests/0016-projects-services.test.sql`.

**Done when**
- [x] CUANDO se aprueba una cotización, EL SISTEMA DEBERÁ crear contrato y proyecto o caso profesional con responsable, fechas y obligaciones.
- [x] CUANDO se actualizan hitos, tareas, entregables o cobros, EL SISTEMA DEBERÁ conservar historia, mostrar avance calculable y vincular hechos económicos.

**Verify**

```powershell
npm run test:db
npm run test:unit -- tests/integration/projects-services.test.ts
npm run typecheck
npm run lint
npm run build
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-13-services` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

## Aceptación del epic

Todas las tareas de este epic están verificadas. Ejecutar las comprobaciones relevantes de regresión y revisar el acceso y la trazabilidad. Actualizar tasks.json solo con resultados reales. Las aprobaciones regulatorias, los datos reales y el despliegue autorizado son actividades de lanzamiento.

