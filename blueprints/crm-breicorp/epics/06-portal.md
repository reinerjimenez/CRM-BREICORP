# Epic 06 — Portal Capital y red de oportunidades

Este epic entrega los flujos verificables del portal de Capital y la red de oportunidades.

| Artículo | Valor |
| --- | --- |
| Epic | 06-portal |
| Tareas | E6-T1, E6-T2 |
| Depende de | 04-capital, 01-base |
| Desbloquea | 07-cierre |

## Stack

Next.js App Router, TypeScript, React, PostgreSQL/Supabase Auth y Storage. Los comandos de BD se ejecutan solo en entorno local aislado con autorización específica; no usar `db:reset` cuando baste aplicar migraciones incrementalmente.

## E6-T1 — Portal de Capital e identidad progresiva

Sprint 12; paso 14. Depende de E4-T4 y E1-T3.

Alta por OTP de correo y estados de identidad: registrado, contacto verificado, en revisión, observado, verificado o suspendido. El perfil puede solicitar y/o invertir. Evidencia de identidad privada y decisión interna independiente. El portal muestra solicitudes propias y datos contractuales asociados; la revisión interna expone solo las acciones que permite cada permiso. La solicitud se mantiene en revisión y no se publica automáticamente.

Archivos actuales: `supabase/migrations/20261226007000_capital_portal_identity_requests.sql`, `src/modules/portal/actions.ts`, `src/app/(portal)/portal/page.tsx`, `src/app/(internal)/capital/identidades/page.tsx`, `src/app/(internal)/layout.tsx`, `src/app/(internal)/capital/comisiones/page.tsx`, `tests/integration/portal.test.ts`, `tests/e2e/portal.spec.ts`, `supabase/tests/0017-capital-portal.test.sql`.

**Criterios de aceptación**

- [x] CUANDO el solicitante verificado remite una solicitud, EL SISTEMA carga sus documentos privados y la envía a revisión; no la publica automáticamente.
- [x] CUANDO un inversionista abre su área, EL SISTEMA muestra inversiones, tasa, cronograma contractual y pagos propios, sin recursos ajenos.
- [x] CUANDO un asesor se autentica, EL SISTEMA limita prospectos, créditos y comisiones a las asignaciones y acciones autorizadas.

**Verificación**

```powershell
npm run test:db
npm run test:unit -- tests/integration/portal.test.ts
npm run test:e2e -- tests/e2e/portal.spec.ts
npm run typecheck
npm run lint
npm run build
```

Ejecutar pruebas de base con datos ficticios en el Supabase local aislado. No marcar la tarea finalizada mientras pgTAP y la revisión E2E no hayan concluido correctamente. Checkpoint: `step-14-portal`.

## E6-T2 ? Red de oportunidades hipotecarias

Sprint 13; paso 15. Depende de E6-T1.

El cat?logo queda deshabilitado por defecto. Una solicitud de activaci?n debe adjuntar referencia de aprobaci?n y motivo; otra persona con permisos y MFA debe revisarla. Las fichas publicables usan resumen y divulgaci?n sanitizados, versionados y aprobados de manera independiente. La consulta del inversionista usa una funci?n que solo devuelve las columnas p?blicas. El inter?s guarda importe y versi?n sin reservar fondos. Las asignaciones propuestas no se aprueban por quien las cre?; una segunda persona las aprueba bajo bloqueo transaccional que impide superar el objetivo.

Archivos actuales: `supabase/migrations/20261226008000_capital_opportunity_marketplace.sql`, `src/modules/capital/marketplace/actions.ts`, `src/app/(internal)/capital/oportunidades/page.tsx`, `src/app/(portal)/portal/capital/oportunidades/page.tsx`, `tests/integration/marketplace.test.ts`, `tests/e2e/portal.spec.ts`, `supabase/tests/0018-capital-marketplace.test.sql`.

**Criterios de aceptaci?n**

- [ ] CUANDO una ficha no est? aprobada o el m?dulo no est? habilitado, EL SISTEMA deniega publicaci?n y consulta externa, incluso por API directa.
- [ ] CUANDO un inversionista verificado manifiesta inter?s, EL SISTEMA guarda la versi?n y el importe como no vinculantes, sin reservar ni formalizar.
- [ ] CUANDO se asignan participaciones simult?neamente, EL SISTEMA impide superar el importe objetivo y conserva la aprobaci?n trazable.

**Verificaci?n**

```powershell
npm run test:db
npm run test:unit -- tests/integration/marketplace.test.ts
npm run test:e2e -- tests/e2e/portal.spec.ts
npm run typecheck
npm run lint
npm run build
```

Las pruebas de base deben correr en Supabase local aislado con fixtures. No usar `db:reset` ni afirmar cierre hasta que pgTAP haya pasado. Checkpoint: `step-15-marketplace`.

## Aceptación del epic

Todas las tareas se verifican con pruebas relevantes de permisos, aislamiento y trazabilidad. `tasks.json` refleja resultados observados. La validación regulatoria, los datos reales y la publicación son actividades posteriores con autorización.
