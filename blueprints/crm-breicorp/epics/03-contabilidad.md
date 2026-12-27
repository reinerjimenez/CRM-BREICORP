# Epic 03 — Tesorería y contabilidad multi-RUC

Este epic entrega los flujos de tesorería y contabilidad multi-ruc verificables.

| Artículo | Valor |
| --- | --- |
| Epic | 03-contabilidad |
| Tareas | E3-T1, E3-T2, E3-T3 |
| Depende de | 02-comercial |
| Desbloquea | 04-capital, 05-servicios, 07-cierre |

## Stack

Next.js App Router · TypeScript · React · Tailwind y componentes shadcn/ui · PostgreSQL/Supabase Auth y Storage · Vercel. Node 26.x; npm y versiones exactas del manifest emitido. Comandos: npm run dev, npm run lint, npm run typecheck, npm run test:unit -- <archivo>, npm run db:start, npm run db:env, npm run db:reset, npm run test:db, npm run test:e2e. Los comandos de BD se ejecutan exclusivamente con autorización para el entorno local de prueba. Datos de prueba ficticios; no usar un proyecto real.

## Directorios y datos

- supabase/migrations/20261225110000_treasury_cash_obligations_budgets.sql
- src/modules/finance/**
- src/app/(internal)/finanzas/**
- tests/integration/treasury.test.ts
- supabase/tests/0004-treasury.test.sql
- supabase/migrations/202612220005_accounting.sql
- src/modules/accounting/**
- src/app/(internal)/contabilidad/**
- tests/integration/accounting.test.ts
- supabase/tests/0005-accounting.test.sql
- supabase/migrations/202612220006_tax.sql
- src/modules/accounting/tax/**
- src/app/(internal)/contabilidad/tributario/**
- tests/integration/tax.test.ts
- supabase/tests/0006-tax.test.sql

## Convenciones y contratos compartidos

Cada registro de gestión posee ámbito de empresa, cada registro contable posee RUC/contribuyente y cada recurso de Capital posee relación con la persona/participación. API interna con JSON de éxito {data} y error {error:{code,message,requestId}}, filtro/paginación en servidor, 401 anónimo, 403 acción denegada, 404 recurso ajeno, 409 conflicto y 422 validación. Importes exactos en céntimos o numeric; contratos versionados; fechas Lima y auditoría UTC. Validar en servidor y RLS, archivos privados. Los movimientos confirmados usan transacción, clave de idempotencia y reverso trazable. Los módulos se conectan por eventos o servicios de dominio con referencia única.

## Tareas

### `E3-T1` — Tesorería, obligaciones y presupuestos

Sprint 3; paso 5. Depende de E2-T1.

**Do**

Caja/bancos, saldo inicial aprobado, categoría, cuentas por cobrar y pagar, obligaciones, movimientos, asignaciones parciales, saldo sin aplicar, reversos, conciliación manual, presupuesto versionado. Diferenciar efectivo, ingreso propio, fondos de terceros y anticipos; usar céntimos/decimal exacto y transacciones con idempotency key.

Archivos: `supabase/migrations/20261225110000_treasury_cash_obligations_budgets.sql`, `src/modules/finance/**`, `src/app/(internal)/finanzas/**`, `tests/integration/treasury.test.ts`, `supabase/tests/0004-treasury.test.sql`.

**Done when**
- [ ] CUANDO se confirma un movimiento válido, EL SISTEMA DEBERÁ registrar una transacción atómica, asignaciones, saldo y auditoría sin duplicar por reintento.
- [ ] CUANDO se transfieren fondos entre cuentas propias, EL SISTEMA DEBERÁ registrar ambos extremos sin computarlos como ingreso o gasto externo.
- [ ] CUANDO se consulta presupuesto filtrado, EL SISTEMA DEBERÁ reconciliar importe planificado, ejecución y empresa.

**Verify**

```powershell
npm run db:reset
npm run test:db
npm run test:unit -- tests/integration/treasury.test.ts
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-05-treasury` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

### `E3-T2` — Contabilidad general multi-RUC

Sprint 4; paso 6. Depende de E3-T1.

**Do**

RUC propios y clientes contables gestionados solo por personal. PCGE versionado, periodos, cuentas, dimensiones, saldos iniciales, journal_entries/lines por partida doble y mapeo de eventos, comprobantes de compras/ventas, ajustes/reversos, conciliación, activos fijos/depreciación y provisiones. Hechos de planillas/inventario se registran contablemente. Diario, mayor, balance y estados por RUC. Reglas/régimen configurables, ningún registro de cliente externo en portal.

Archivos: `supabase/migrations/202612220005_accounting.sql`, `src/modules/accounting/**`, `src/app/(internal)/contabilidad/**`, `tests/integration/accounting.test.ts`, `supabase/tests/0005-accounting.test.sql`.

**Done when**
- [ ] CUANDO se contabiliza una transacción aprobada, EL SISTEMA DEBERÁ generar un asiento equilibrado con origen único y no duplicarlo.
- [ ] CUANDO un periodo está cerrado o el RUC no autorizado, EL SISTEMA DEBERÁ bloquear contabilización ordinaria y acceso ajeno.
- [ ] CUANDO se calcula depreciación de un activo ficticio, EL SISTEMA DEBERÁ generar asiento revisable según regla vigente sin cambiar periodos cerrados.

**Verify**

```powershell
npm run db:reset
npm run test:db
npm run test:unit -- tests/integration/accounting.test.ts
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-06-accounting` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

### `E3-T3` — Libros, impuestos y cierre fiscal

Sprint 5; paso 7. Depende de E3-T2.

**Do**

Gestión tributaria por contribuyente y periodo: reglas actualizables con fuente y aprobación; IGV/renta y obligaciones aplicables, retenciones/percepciones/detracciones/ITAN cuando corresponda; papeles de trabajo, SIRE/PLE aplicables, importar/expedir formatos revisados, registrar constancia y pago manual. Emisión permanece SaaS y la presentación se hace fuera del sistema. Revisión profesional antes de vigencia real.

Archivos: `supabase/migrations/202612220006_tax.sql`, `supabase/migrations/20261225232129_tax_rule_governance.sql`, `supabase/migrations/20261225232718_tax_workpapers_and_filing_evidence.sql`, `supabase/migrations/20261225232944_tax_workpapers_book_exports.sql`, `supabase/migrations/20261225234144_tax_filing_conflict_guard.sql`, `supabase/migrations/20261225234613_tax_regimes_and_format_governance.sql`, `src/modules/accounting/tax/**`, `src/app/(internal)/contabilidad/tributario/**`, `tests/integration/tax.test.ts`, `supabase/tests/0006-tax.test.sql`, `supabase/tests/0007-tax-workflows.test.sql`.

**Done when**
- [x] CUANDO se prepara un periodo fiscal, EL SISTEMA DEBERÁ seleccionar régimen y reglas por fecha y RUC; reglas incompletas bloquean el cálculo.
- [x] CUANDO un contador genera un libro o archivo, EL SISTEMA DEBERÁ validar versión de formato, datos y asiento asociado.
- [x] CUANDO no existe constancia de presentación manual, EL SISTEMA DEBERÁ mantener el registro sin estado presentado.

**Verify**

```powershell
npm run db:reset
npm run test:db
npm run test:unit -- tests/integration/tax.test.ts
```

Cada comando debe finalizar con código 0; las verificaciones comprueban los criterios anteriores con datos ficticios. El archivo de pruebas indicado forma parte de la tarea.

**Checkpoint** `step-07-tax` (crear tras pruebas satisfactorias, siguiendo las autorizaciones de Git).

## Aceptación del epic

Todas las tareas de este epic están verificadas. Ejecutar las comprobaciones relevantes de regresión y revisar el acceso y la trazabilidad. Actualizar tasks.json solo con resultados reales. Las aprobaciones regulatorias, los datos reales y el despliegue autorizado son actividades de lanzamiento.

