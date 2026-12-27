# Epic 07 — Reportes, calidad y despliegue

Este epic entrega los flujos de reportes, calidad y despliegue verificables.

| Artículo | Valor |
| --- | --- |
| Epic | 07-cierre |
| Tareas | E7-T1, E7-T2 |
| Depende de | 04-capital, 05-servicios, 06-portal, 03-contabilidad |
| Desbloquea | Lanzamiento |

## Stack

Next.js App Router · TypeScript · React · Tailwind y componentes shadcn/ui · PostgreSQL/Supabase Auth y Storage · Vercel. Node 26.x; npm y versiones exactas del manifest emitido. Comandos: npm run dev, npm run lint, npm run typecheck, npm run test:unit -- <archivo>, npm run db:start, npm run db:env, npm run db:reset, npm run test:db, npm run test:e2e. Los comandos de BD se ejecutan exclusivamente con autorización para el entorno local de prueba. Datos de prueba ficticios; no usar un proyecto real.

## Directorios y datos

- supabase/migrations/20261226200726_reports_alerts_indexes.sql
- src/modules/reports/**
- src/app/api/reports/[report]/route.ts
- src/app/(internal)/reportes/**
- src/modules/notifications/**
- tests/integration/reports.test.ts
- supabase/tests/0019-reports-alerts.test.sql
- tests/e2e/business-critical.spec.ts
- tests/integration/security-regression.test.ts
- docs/operacion/**
- .github/workflows/ci.yml

## Convenciones y contratos compartidos

Cada registro de gestión posee ámbito de empresa, cada registro contable posee RUC/contribuyente y cada recurso de Capital posee relación con la persona/participación. API interna con JSON de éxito {data} y error {error:{code,message,requestId}}, filtro/paginación en servidor, 401 anónimo, 403 acción denegada, 404 recurso ajeno, 409 conflicto y 422 validación. Importes exactos en céntimos o numeric; contratos versionados; fechas Lima y auditoría UTC. Validar en servidor y RLS, archivos privados. Los movimientos confirmados usan transacción, clave de idempotencia y reverso trazable. Los módulos se conectan por eventos o servicios de dominio con referencia única.

## Tareas

### `E7-T1` — Reportes, alertas y exportaciones

Sprint 14; paso 16. Depende de E4-T4, E5-T1, E5-T2, E6-T2, E3-T3.

**Do**

Indicadores fechados, empresa/área/periodo, excluyen fondos terceros y anticipos recuperados de ingreso propio. Reportes contables separados por RUC, gerenciales consolidados solo empresas propias. Alertas in-app derivadas de obligaciones y tareas, seguimiento de vencimientos; exportaciones PDF/Excel y documentos. Paginación/índices y no cache compartido entre permisos.

Archivos: `supabase/migrations/20261226200726_reports_alerts_indexes.sql`, `src/modules/reports/**`, `src/app/api/reports/[report]/route.ts`, `src/app/(internal)/reportes/**`, `src/modules/notifications/**`, `tests/integration/reports.test.ts`, `supabase/tests/0019-reports-alerts.test.sql`.

**Done when**
- [x] CUANDO gerencia filtra periodo, empresa o área, EL SISTEMA DEBERÁ mostrar ingresos/gastos/rentabilidad, clientes, campañas, mora, cartera, colocación, comisiones, inversiones, proyectos, productividad y anticipos conciliados con los datos de origen.
- [x] CUANDO un usuario genera PDF/Excel, EL SISTEMA DEBERÁ respetar filtros y permisos y no incluir datos de otros RUC o participantes.
- [x] CUANDO vence una obligación o renovación, EL SISTEMA DEBERÁ mostrar una alerta propia con importe/estado y responsable, sin duplicaciones.

**Verify**

```powershell
npm run test:db # Supabase local incremental; no db:reset; requires specific authorization
npm run test:unit -- tests/integration/reports.test.ts
npm run typecheck
npm run lint
npm run build
npm run typecheck
npm run lint
npm run build
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-16-reports` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

### `E7-T2` — Hardening, pruebas integrales y entrega

Sprint 15; paso 17. Depende de E7-T1.

**Do**

Pruebas integrales, carga ficticia 10k personas/100k registros, 50 sesiones, seguridad de clientes/asesores/RUC, WCAG, restauración en entorno de prueba. CI entornos independientes, documentación de rollback, manual de operación. All Deploy en staging y autorización separada de producción; aprobaciones del contador/propietario y marco regulatorio son lista de lanzamiento, no pruebas que el agente auto-certifica.

Archivos: `tests/e2e/business-critical.spec.ts`, `tests/integration/security-regression.test.ts`, `docs/operacion/**`, `.github/workflows/ci.yml`.

**Done when**
- [ ] CUANDO se ejecuta la suite end-to-end con cuentas independientes, EL SISTEMA DEBERÁ superar flujos críticos, aislamiento, errores y navegación responsive.
- [ ] CUANDO se pierde un entorno de prueba, EL SISTEMA DEBERÁ permitir restaurar datos y archivos con comprobación de integridad y conciliación.
- [ ] CUANDO se ejecuta la auditoría de publicación, EL SISTEMA DEBERÁ producir un candidato verificable sin datos reales ni secretos expuestos y con el catálogo deshabilitado mientras no exista validación.

**Verify**

```powershell
npm run lint
npm run typecheck
npm run test:unit
npm run test:db
npm run test:e2e
npm run build
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-17-release` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

## Aceptación del epic

Todas las tareas de este epic están verificadas. Ejecutar las comprobaciones relevantes de regresión y revisar el acceso y la trazabilidad. Actualizar tasks.json solo con resultados reales. Las aprobaciones regulatorias, los datos reales y el despliegue autorizado son actividades de lanzamiento.


