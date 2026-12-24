# Epic 06 — Portal Capital y red de oportunidades

Este epic entrega los flujos de portal capital y red de oportunidades verificables.

| Artículo | Valor |
| --- | --- |
| Epic | 06-portal |
| Tareas | E6-T1, E6-T2 |
| Depende de | 04-capital, 01-base |
| Desbloquea | 07-cierre |

## Stack

Next.js App Router · TypeScript · React · Tailwind y componentes shadcn/ui · PostgreSQL/Supabase Auth y Storage · Vercel. Node 26.x; npm y versiones exactas del manifest emitido. Comandos: npm run dev, npm run lint, npm run typecheck, npm run test:unit -- <archivo>, npm run db:start, npm run db:env, npm run db:reset, npm run test:db, npm run test:e2e. Los comandos de BD se ejecutan exclusivamente con autorización para el entorno local de prueba. Datos de prueba ficticios; no usar un proyecto real.

## Directorios y datos

- supabase/migrations/202612220013_portal.sql
- src/modules/portal/**
- src/app/(portal)/portal/capital/**
- tests/integration/portal.test.ts
- tests/e2e/portal.spec.ts
- supabase/tests/0013-portal.test.sql
- supabase/migrations/202612220014_opportunities.sql
- src/modules/capital/marketplace/**
- src/app/(internal)/capital/oportunidades/**
- src/app/(portal)/portal/capital/oportunidades/**
- tests/integration/marketplace.test.ts
- supabase/tests/0014-opportunities.test.sql

## Convenciones y contratos compartidos

Cada registro de gestión posee ámbito de empresa, cada registro contable posee RUC/contribuyente y cada recurso de Capital posee relación con la persona/participación. API interna con JSON de éxito {data} y error {error:{code,message,requestId}}, filtro/paginación en servidor, 401 anónimo, 403 acción denegada, 404 recurso ajeno, 409 conflicto y 422 validación. Importes exactos en céntimos o numeric; contratos versionados; fechas Lima y auditoría UTC. Validar en servidor y RLS, archivos privados. Los movimientos confirmados usan transacción, clave de idempotencia y reverso trazable. Los módulos se conectan por eventos o servicios de dominio con referencia única.

## Tareas

### `E6-T1` — Portal de Capital e identidad progresiva

Sprint 12; paso 14. Depende de E4-T4, E1-T3.

**Do**

Alta pública por OTP correo, niveles registrado/contacto verificado/identidad en revisión/observado/verificado/suspendido. Perfil solicitante/inversionista ambos posibles por autorización. Evidencia de identidad y revisión; colaboradores por alta administrativa. Portal responsive Capital con solicitudes propias, propuestas asignadas, inversiones, pagos, contratos y documentos. Otros clientes de Breicorp no tienen cuenta. Protecciones RLS y URL privadas.

Archivos: `supabase/migrations/202612220013_portal.sql`, `src/modules/portal/**`, `src/app/(portal)/portal/capital/**`, `tests/integration/portal.test.ts`, `tests/e2e/portal.spec.ts`, `supabase/tests/0013-portal.test.sql`.

**Done when**
- [ ] CUANDO el solicitante verificado remite una solicitud, EL SISTEMA DEBERÁ cargar sus documentos privados y enviarla a revisión; no se publica automáticamente.
- [ ] CUANDO un inversionista abre su área, EL SISTEMA DEBERÁ mostrar inversiones, tasa y cronograma contractual y pagos propios, sin recursos ajenos.
- [ ] CUANDO un asesor interno o externo se autentica, EL SISTEMA DEBERÁ permitir únicamente prospectos, créditos y comisiones asignados y acciones autorizadas.

**Verify**

```powershell
npm run db:reset
npm run test:db
npm run test:unit -- tests/integration/portal.test.ts
npm run test:e2e -- tests/e2e/portal.spec.ts
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-14-portal` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

### `E6-T2` — Red de oportunidades hipotecarias

Sprint 13; paso 15. Depende de E6-T1.

**Do**

Borrador/revisión/aprobado/publicado/pausado/cerrado/retirado. Fichas sanitizadas con datos mínimos autorizados, revisión legal de obligaciones de divulgación, versionado, interés/estado, reservas operativas explícitas, asignación y formalización humana. Habilitación por configuración protegida y verificación en servidor/datos; por defecto inactiva en producción. Datos ficticios para pruebas. Activación real solo tras validación regulatoria registrada.

Archivos: `supabase/migrations/202612220014_opportunities.sql`, `src/modules/capital/marketplace/**`, `src/app/(internal)/capital/oportunidades/**`, `src/app/(portal)/portal/capital/oportunidades/**`, `tests/integration/marketplace.test.ts`, `supabase/tests/0014-opportunities.test.sql`.

**Done when**
- [ ] CUANDO una ficha no está aprobada por Breicorp o el módulo no está habilitado, EL SISTEMA DEBERÁ denegar publicación y consulta externa incluso por API directa.
- [ ] CUANDO un inversionista verificado manifiesta interés, EL SISTEMA DEBERÁ guardar versión e importe no vinculante, sin reservar ni formalizar automáticamente.
- [ ] CUANDO se asignan participaciones simultáneamente, EL SISTEMA DEBERÁ impedir superar el importe objetivo y preservar trazabilidad de aprobación.

**Verify**

```powershell
npm run db:reset
npm run test:db
npm run test:unit -- tests/integration/marketplace.test.ts
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-15-marketplace` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

## Aceptación del epic

Todas las tareas de este epic están verificadas. Ejecutar las comprobaciones relevantes de regresión y revisar el acceso y la trazabilidad. Actualizar tasks.json solo con resultados reales. Las aprobaciones regulatorias, los datos reales y el despliegue autorizado son actividades de lanzamiento.

