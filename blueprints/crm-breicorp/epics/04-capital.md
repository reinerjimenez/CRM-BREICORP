# Epic 04 — Créditos hipotecarios, simulador y cobranza

Este epic entrega los flujos de créditos hipotecarios, simulador y cobranza verificables.

| Artículo | Valor |
| --- | --- |
| Epic | 04-capital |
| Tareas | E4-T1, E4-T2, E4-T3, E4-T4 |
| Depende de | 03-contabilidad, 01-base, 02-comercial |
| Desbloquea | 06-portal, 07-cierre |

## Stack

Next.js App Router · TypeScript · React · Tailwind y componentes shadcn/ui · PostgreSQL/Supabase Auth y Storage · Vercel. Node 26.x; npm y versiones exactas del manifest emitido. Comandos: npm run dev, npm run lint, npm run typecheck, npm run test:unit -- <archivo>, npm run db:start, npm run db:env, npm run db:reset, npm run test:db, npm run test:e2e. Los comandos de BD se ejecutan exclusivamente con autorización para el entorno local de prueba. Datos de prueba ficticios; no usar un proyecto real.

## Directorios y datos

- supabase/migrations/202612220007_tariffs.sql
- src/modules/capital/simulation/**
- src/app/(internal)/capital/simulador/**
- tests/unit/simulation.test.ts
- tests/integration/tariffs.test.ts
- supabase/tests/0007-tariffs.test.sql
- supabase/migrations/202612220008_loan_applications.sql
- src/modules/capital/applications/**
- src/app/(internal)/capital/expedientes/**
- tests/integration/loan-applications.test.ts
- supabase/tests/0008-loan_applications.test.sql
- supabase/migrations/202612220009_loans.sql
- src/modules/capital/loans/**
- src/app/(internal)/capital/creditos/**
- tests/integration/loans.test.ts
- supabase/tests/0009-loans.test.sql
- supabase/migrations/202612220010_loan_payments.sql
- src/modules/capital/collections/**
- src/app/(internal)/capital/cobranzas/**
- tests/integration/loan-payments.test.ts
- supabase/tests/0010-loan_payments.test.sql

## Convenciones y contratos compartidos

Cada registro de gestión posee ámbito de empresa, cada registro contable posee RUC/contribuyente y cada recurso de Capital posee relación con la persona/participación. API interna con JSON de éxito {data} y error {error:{code,message,requestId}}, filtro/paginación en servidor, 401 anónimo, 403 acción denegada, 404 recurso ajeno, 409 conflicto y 422 validación. Importes exactos en céntimos o numeric; contratos versionados; fechas Lima y auditoría UTC. Validar en servidor y RLS, archivos privados. Los movimientos confirmados usan transacción, clave de idempotencia y reverso trazable. Los módulos se conectan por eventos o servicios de dominio con referencia única.

## Tareas

### `E4-T1` — Tarifarios y simulador de hipoteca

Sprint 6; paso 8. Depende de E3-T1.

**Do**

Catálogo inicialmente vacío por monto/rango/moneda/vigencia, tasa de prestatario e inversionista/empresa, plazo, comisión y reparto, gastos fijos/porcentuales con base y beneficiario, mora, anticipos, cancelación y prórroga. Interés mensual = principal pendiente × tasa, reparto por aportes/tasas individuales, diferencia empresa. Generar propuestas PDF separadas por perspectiva autorizada. Casos límite con S/20k, S/100k, S/1m usados solo como fixture de folleto vigente.

Archivos: `supabase/migrations/20261225235900_capital_tariffs_simulator.sql`, `src/modules/capital/simulation/**`, `src/app/(internal)/capital/simulador/**`, `src/app/api/capital/simulations/**`, `tests/unit/simulation.test.ts`, `tests/integration/tariffs.test.ts`, `supabase/tests/0011-capital-tariffs.test.sql`.

**Done when**
- [x] CUANDO el dueño configura el ejemplo de S/ 50 000, EL SISTEMA DEBERÁ calcular interés S/ 2 500, inversionista S/ 2 000, empresa S/ 500, colocación S/ 2 000, asesor S/ 1 000 y notaría S/ 750.
- [x] CUANDO no existe asesor, EL SISTEMA DEBERÁ asignar la comisión total a Breicorp; un tarifario ausente o con rangos solapados impide la simulación válida.
- [x] CUANDO una nueva regla se activa, EL SISTEMA DEBERÁ preservar la versión pactada de las operaciones anteriores.

**Verify**

```powershell
npm run db:reset
npm run test:db
npm run test:unit -- tests/unit/simulation.test.ts tests/integration/tariffs.test.ts
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-08-tariffs` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

### `E4-T2` — Expediente, garantía y aprobación

Sprint 7; paso 9. Depende de E4-T1, E1-T3, E2-T1.

**Do**

Solicitud/expediente, garantías, propietarios múltiples, tasación, documentación privada y estado (consulta/evaluación/revisión/propuesta/aprobación/formalización/formalizado/rechazado/cancelado). Revisión y aprobación trazadas. Asociar asesores internos/externos, inversionistas, versión de propuesta y evidencia de titularidad/conformidad. Separar información interna de propuesta autorizada a participantes.

Archivos: `supabase/migrations/20261226000000_loan_applications_guarantees.sql`, `supabase/migrations/20261226001000_loan_application_private_docs_investors.sql`, `supabase/migrations/20261226002000_capital_application_document_rls.sql`, `supabase/migrations/20261226003000_capital_application_file_labels.sql`, `src/modules/capital/applications/**`, `src/app/(internal)/capital/expedientes/**`, `tests/integration/loan-applications.test.ts`, `supabase/tests/0012-loan-applications.test.sql`.

**Done when**
- [x] CUANDO se presenta un expediente, EL SISTEMA DEBERÁ registrar solicitante, inmueble, tasación, titulares y documentos privados y permitir observaciones.
- [x] CUANDO falta conformidad de un titular o documento requerido, EL SISTEMA DEBERÁ bloquear formalización; solo un propietario autorizado aprueba condiciones.

**Verify**

```powershell
npm run db:reset
npm run test:db
npm run test:unit -- tests/integration/loan-applications.test.ts
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-09-applications` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

### `E4-T3` — Formalización, aportes y cronogramas

Sprint 8; paso 10. Depende de E4-T2.

**Do**

Versiones contractuales congeladas, participaciones individuales, evidencia de desembolso y devolución principal entre partes, cobertura final contractualmente explícita (ninguna/parcial/total). Activación tras evidencia, calendario mensual con día pactado, último día si corresponde, principal al vencimiento; revisionar obligaciones futuras solo con acuerdo aprobado.

Archivos: `supabase/migrations/20261226004000_loans_funding_schedules.sql`, `src/modules/capital/loans/**`, `src/app/(internal)/capital/creditos/**`, `src/app/(internal)/layout.tsx`, `tests/integration/loans.test.ts`, `supabase/tests/0013-loan-contracts.test.sql`.

**Done when**
- [x] CUANDO se activa un préstamo formalizado, EL SISTEMA DEBERÁ exigir que aportaciones sumen el principal y evidencia de desembolso.
- [x] CUANDO hay dos aportantes de S/ 30 000 y S/ 20 000 al 4 %, EL SISTEMA DEBERÁ generar derechos S/ 1 200 y S/ 800, interés mensual total deudor S/ 2 500 y principal final S/ 50 000.
- [x] CUANDO se formaliza el contrato, EL SISTEMA DEBERÁ conservar cobertura de principal y condiciones configuradas sin dependencia de tarifarios futuros.

**Verify**

```powershell
npm run test:db
npm run test:unit -- tests/integration/loans.test.ts
npm run typecheck
npm run lint
npm run build
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-10-loans` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

### `E4-T4` — Cobranza, liquidaciones y anticipos

Sprint 9; paso 11. Depende de E4-T3, E3-T2, E3-T3.

**Do**

Cobros y pagos registrados manualmente, flujo de intereses administrados, anticipo de interés con fondos propios y adelanto principal solo bajo cobertura contractual aprobada, recuperación por obligación y periodo. Comisiones asesor y propia, gastos, evidencia, conciliación tesorería y hechos contables por origen. Reintentos concurrentes y reverso, no activar transferencias bancarias. Cierre con evidencia y saldos.

Archivos: `supabase/migrations/202612220010_loan_payments.sql`, `src/modules/capital/collections/**`, `src/app/(internal)/capital/cobranzas/**`, `tests/integration/loan-payments.test.ts`, `supabase/tests/0010-loan_payments.test.sql`.

**Done when**
- [x] CUANDO Breicorp cobra S/ 2 500, EL SISTEMA DEBERÁ separar S/ 2 000 de obligación de inversionista y S/ 500 de ingreso propio sin duplicar efectivo.
- [x] CUANDO el prestatario no paga y Breicorp liquida S/ 2 000 en fecha, EL SISTEMA DEBERÁ registrar anticipo y deuda pendiente; recuperaciones posteriores no duplican liquidación ni ingreso.
- [x] CUANDO hay mora, prórroga, pago parcial o anticipado, EL SISTEMA DEBERÁ aplicar la política versionada, auditar y mantener importes y estado coherentes.

**Verify**

```powershell
npm run test:db
npm run test:unit -- tests/integration/loan-payments.test.ts
npm run typecheck
npm run lint
npm run build
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-11-collections` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

## Aceptación del epic

Todas las tareas de este epic están verificadas. Ejecutar las comprobaciones relevantes de regresión y revisar el acceso y la trazabilidad. Actualizar tasks.json solo con resultados reales. Las aprobaciones regulatorias, los datos reales y el despliegue autorizado son actividades de lanzamiento.

