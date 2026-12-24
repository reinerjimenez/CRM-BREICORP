# CRM Breicorp — Blueprint definitivo

Sprint 0 · Blueprint de planificación aprobado por el propietario · The Architect · Diciembre 2026.
Este paquete es la especificación de construcción. Los archivos `epics/` describen las tareas ejecutables; `tasks.json` mantiene su estado. Los documentos fuente de análisis se encuentran en [planificacion](../../planificacion). La evidencia técnica se registra en [validation.md](validation.md).

## 1. Project Overview & Non-Goals

Visión: plataforma interna única para Breicorp y Breicorp Capital y portal hipotecario externo, con separación por empresa, RUC, área y actor. Gestionar desde prospecto hasta operación, finanzas, contabilidad, documentos y resultados. Equipo inicial de seis colaboradores con estructura ampliable: propietario/CEO/administrador, marketing, desarrollo, dos contables y pasante administrativa; se pueden habilitar nuevos puestos y propietarios. Los propietarios habilitados tienen alcance completo y aprobación individual.

Alcance: CRM comercial, marketing, administración, SaaS de facturación, proyectos digitales, servicios profesionales, finanzas, contabilidad integral por contribuyente (ambas empresas y clientes contables, acceso interno), créditos hipotecarios y portal para solicitantes/prestatarios e inversionistas. Asesores internos/externos asignados. Los prospectos pueden ingresar por formulario público y equipo interno. La red de oportunidades se activa tras validación regulatoria aplicable.

Fuera de v1: portal externo de otros servicios, emisión electrónica propia, presentación automática a SUNAT, sincronización automática con WhatsApp/bancos/SaaS, nómina e inventario operativos, chat público, ejecución automática de transferencias. Ingreso histórico manual. Facturación se realiza en SaaS existente.

Éxito: todos los requisitos incluidos y criterios de aceptación de la matriz aprobados; cifras reproducibles, aislamiento entre empresas/contribuyentes, documentos privados. Objetivo de ensayo de 10 000 personas, 100 000 registros y 50 sesiones concurrentes; comprobar p95 lectura < 2 s y escritura < 3 s en condiciones documentadas. RPO 24 h y RTO 8 h como objetivos iniciales sujetos a ensayo.

## 2. Tech Stack

Monolito modular Next.js App Router + React/TypeScript, Tailwind CSS y componentes accesibles shadcn/ui. Supabase PostgreSQL 17, Auth, Storage y RLS; migraciones SQL y funciones transaccionales. Vercel Node runtime. Node 26.15.1 LTS y npm 11.21.3, comprobados en distribución oficial https://nodejs.org/dist/v26.15.1/ y https://vercel.com/docs/functions/runtimes/node-js/node-js-versions.

Pines de paquete cotejados con registro npm en esta sesión (diciembre de 2026). El manifiesto operativo está en workspace/package.json. TypeScript 6 se mantiene por compatibilidad con eslint-config-next. ESLint 9.39.5 es el pin compatible con sus plugins actuales y npm indica que esa línea terminó soporte; en Sprint 1 comprobar una combinación soportada antes de actualizar; las versiones de infraestructura gestionada se verifican de nuevo al despliegue.

| Paquete | Versión | Estado | Registro |
| --- | --- | --- | --- |
| @hookform/resolvers | 7.0.26 | VERIFIED | https://registry.npmjs.org/%40hookform%2Fresolvers/7.0.26 |
| @opentelemetry/api | 1.10.0 | VERIFIED | https://registry.npmjs.org/%40opentelemetry%2Fapi/1.10.0 |
| @radix-ui/react-dialog | 1.3.6 | VERIFIED | https://registry.npmjs.org/%40radix-ui%2Freact-dialog/1.3.6 |
| @radix-ui/react-dropdown-menu | 2.3.1 | VERIFIED | https://registry.npmjs.org/%40radix-ui%2Freact-dropdown-menu/2.3.1 |
| @radix-ui/react-label | 2.1.21 | VERIFIED | https://registry.npmjs.org/%40radix-ui%2Freact-label/2.1.21 |
| @radix-ui/react-select | 2.5.1 | VERIFIED | https://registry.npmjs.org/%40radix-ui%2Freact-select/2.5.1 |
| @radix-ui/react-slot | 1.5.4 | VERIFIED | https://registry.npmjs.org/%40radix-ui%2Freact-slot/1.5.4 |
| @supabase/ssr | 0.12.7 | VERIFIED | https://registry.npmjs.org/%40supabase%2Fssr/0.12.7 |
| @supabase/supabase-js | 2.121.0 | VERIFIED | https://registry.npmjs.org/%40supabase%2Fsupabase-js/2.121.0 |
| @tanstack/react-table | 9.3.7 | VERIFIED | https://registry.npmjs.org/%40tanstack%2Freact-table/9.3.7 |
| class-variance-authority | 0.7.1 | VERIFIED | https://registry.npmjs.org/class-variance-authority/0.7.1 |
| clsx | 2.1.1 | VERIFIED | https://registry.npmjs.org/clsx/2.1.1 |
| decimal.js | 10.6.0 | VERIFIED | https://registry.npmjs.org/decimal.js/10.6.0 |
| exceljs | 4.4.0 | VERIFIED | https://registry.npmjs.org/exceljs/4.4.0 |
| lucide-react | 1.96.0 | VERIFIED | https://registry.npmjs.org/lucide-react/1.96.0 |
| next | 16.5.3 | VERIFIED | https://registry.npmjs.org/next/16.5.3 |
| pdf-lib | 1.17.1 | VERIFIED | https://registry.npmjs.org/pdf-lib/1.17.1 |
| react | 19.3.1 | VERIFIED | https://registry.npmjs.org/react/19.3.1 |
| react-dom | 19.3.1 | VERIFIED | https://registry.npmjs.org/react-dom/19.3.1 |
| react-hook-form | 7.94.0 | VERIFIED | https://registry.npmjs.org/react-hook-form/7.94.0 |
| react-is | 19.3.1 | VERIFIED | https://registry.npmjs.org/react-is/19.3.1 |
| recharts | 3.11.3 | VERIFIED | https://registry.npmjs.org/recharts/3.11.3 |
| tailwind-merge | 3.7.3 | VERIFIED | https://registry.npmjs.org/tailwind-merge/3.7.3 |
| zod | 4.6.7 | VERIFIED | https://registry.npmjs.org/zod/4.6.7 |
| @playwright/test | 1.66.1 | VERIFIED | https://registry.npmjs.org/%40playwright%2Ftest/1.66.1 |
| @tailwindcss/postcss | 4.3.5 | VERIFIED | https://registry.npmjs.org/%40tailwindcss%2Fpostcss/4.3.5 |
| @types/node | 26.6.12 | VERIFIED | https://registry.npmjs.org/%40types%2Fnode/26.6.12 |
| @types/react | 19.3.4 | VERIFIED | https://registry.npmjs.org/%40types%2Freact/19.3.4 |
| @types/react-dom | 19.3.0 | VERIFIED | https://registry.npmjs.org/%40types%2Freact-dom/19.3.0 |
| eslint | 9.39.5 | VERIFIED | https://registry.npmjs.org/eslint/9.39.5 |
| eslint-config-next | 16.5.3 | VERIFIED | https://registry.npmjs.org/eslint-config-next/16.5.3 |
| jiti | 2.7.0 | VERIFIED | https://registry.npmjs.org/jiti/2.7.0 |
| postcss | 8.5.35 | VERIFIED | https://registry.npmjs.org/postcss/8.5.35 |
| shadcn | 4.24.1 | VERIFIED | https://registry.npmjs.org/shadcn/4.24.1 |
| supabase | 3.8.0 | VERIFIED | https://registry.npmjs.org/supabase/3.8.0 |
| tailwindcss | 4.3.5 | VERIFIED | https://registry.npmjs.org/tailwindcss/4.3.5 |
| typescript | 6.0.3 | VERIFIED | https://registry.npmjs.org/typescript/6.0.3 |
| vite | 8.4.5 | VERIFIED | https://registry.npmjs.org/vite/8.4.5 |
| vitest | 5.1.2 | VERIFIED | https://registry.npmjs.org/vitest/5.1.2 |

## 3. Directory Structure

```text
src/app/(auth)/             registro, acceso, recuperación
src/app/(internal)/         CRM, finanzas, contabilidad, capital, servicios, administración
src/app/(portal)/           solicitudes, oportunidades, inversiones, documentos, pagos
src/app/api/                health y descargas autorizadas
src/components/             componentes UI y composición
src/modules/                módulos de dominio, schemas, services, repositories
src/lib/supabase/           clientes server/browser, autorización
src/lib/money/              Decimal y reglas de precisión
supabase/migrations/        SQL de esquema, restricciones, RLS, RPC
supabase/tests/             pgTAP
tests/{unit,integration,e2e}/
scripts/                    arranque y entorno local
```

La lista de archivos exactos de cada paso está en tasks.json y en las épicas. Evitar importaciones de cliente hacia módulos server-only.

## 4. Data Model

UUID, timestamps UTC, fechas operativas America/Lima, PEN y código de moneda explícito, cantidades numeric(18,2), tasas numeric(12,8); Decimal y redondeo por regla contractual. Toda entidad mutable contiene empresa o contribuyente directamente o por relación verificable, actor y fechas. PK, FK, unique, check y restricciones de no solapamiento según dominio. Relaciones principales:

- Organización: companies, departments, profiles, memberships, roles, role_permissions, taxpayer_assignments, audit_events.
- Comercial: parties/contact_points, leads, opportunities, activities, campaigns, contracts, files.
- Finanzas: bank_accounts, cash_accounts, financial_movements, receivables, payables, reconciliations, budgets y líneas; importe y origen únicos.
- Contabilidad: taxpayers, tax_regime_versions, accounting_periods, accounts, journal_entries/lines, source_documents, purchases, sales, assets, depreciation, provisions, statutory_obligations, tax_rule_versions, book_exports y tax_workpapers. Partida doble por RUC/periodo, débitos=créditos, asientos confirmados reversibles mediante asiento inverso, cierre y reapertura autorizada. Registro contable de planillas/inventario. Validar vigencia y formularios con contador y normativa oficial SUNAT.
- Capital: tariff_versions/ranges, simulations, applications, properties, property_owners, ownership_consents, valuations, legal_reviews, loans, loan_participants, loan_terms_snapshots, schedules, receipts, allocations, investor_disbursements, advisor_commissions, advance_balances, recoveries, collection_actions, signed_documents, releases. Una solicitud puede agrupar varios propietarios, una operación varios inversores. Inversión asignada no supera el monto de la operación.
- Servicios: subscriptions, renewals, support_cases, projects, milestones, deliverables, service_engagements.
- Portal: identity_verifications, portal_profiles, property_publications, investment_interests, notification_events; acceso por relación. Vista de inversión con datos mínimos y tasa individual.

Índices por company_id, taxpayer_id, person_id, status, fechas y claves FK; índice único por origen/idempotencia de hecho económico. Paginación keyset para listas grandes. Cambios por migración, RLS por defecto; semilla local ficticia sin tarifas productivas, identidades ni credenciales reales. Ver detalle conceptual en documentación de datos y contrato en épicas.

**Reglas de crédito**: tarifario editable y versionado por tramos/moneda/fecha/plazo, tasa prestatario, tasa inversor, comisión colocación, reparto asesor, gastos notariales, cobertura, mora y condiciones de pagos/prórrogas. Selección inequívoca del tramo y bloqueo de instantánea al aprobar contrato; modificación por nuevo acuerdo trazado. Ejemplo de prueba (no tarifa predeterminada): S/ 50 000 al 5% mensual = S/ 2 500; inversor 4%=S/ 2 000; ingreso mensual de Capital S/ 500. Colocación 4%=S/ 2 000, con asesor 50% para cada parte (S/ 1 000), sin asesor S/ 2 000 para Capital; notario S/ 750. Principal al vencimiento, los flujos normales de principal son entre las partes; Capital gestiona cobro de interés y paga al inversionista puntualmente aun si el deudor se retrasa, registrando adelanto propio y posterior recuperación. Cobertura del principal según contrato. Los titulares del inmueble deben consentir. Al inversionista nunca se muestra tasa del prestatario ni margen empresa.

## 5. API Design

Server Actions para formularios y consultas server-side; Route Handlers para health, archivos y operaciones que requieran HTTP. Zod valida entradas, autorización en servidor más RLS; respuestas y errores tipados, fechas ISO, paginación y filtros controlados. No confiar en importe o perfil recibido del navegador.

| Interfaz | Entrada y salida / control |
| --- | --- |
| GET /api/health | 200 {"status":"ok"}; POST 405; sin datos privados |
| GET /api/documents/[id] | id UUID; autorización por vínculo/ámbito; 404 si no accesible; URL firmada de caducidad breve |
| POST /api/reports/[report] | filtros tipados y ámbito activo, resultado PDF/XLSX privado; auditoría |
| simulateLoan | importe, fecha, plazo, escenario; devuelve instantánea según rol; auditar versión |
| approveApplication / publishOpportunity | id + versión esperada, requisitos completos, rol autorizado y gate de modalidad; transacción y audit |
| assignInvestment | interés, monto, idempotency key; transacción con bloqueo contra exceso; resultado confirmado |
| recordPayment / advanceInvestor | importe, fecha, evidencia, idempotency key; RPC transaccional con reparto y trazabilidad |
| postJournal / reverseJournal | hecho económico, líneas y periodo abierto; balance y referencia única; RPC |
| prepareTaxExport | contribuyente, periodo y versión normativa; revisión humana, archivo versionado privado |

401 sin sesión cuando requerida; 403 rol insuficiente; 404 para ocultar existencia ajena; 409 conflicto de estado/idempotencia; 422 validación; 429 controles de abuso; 500 genérico y correlación. Los nombres internos se fijan por tarea sin duplicar operaciones.

## 6. Frontend Architecture

Rutas internas /inicio, /comercial, /marketing, /finanzas, /contabilidad, /capital, /servicios, /reportes, /configuracion; portal /portal/capital/inicio, /portal/capital/solicitudes, /portal/capital/oportunidades, /portal/capital/inversiones, /portal/capital/cobros, /portal/capital/documentos, /portal/capital/cuenta. Auth /acceso, /registro, /verificar, /recuperar. Layouts con navegación según capacidades; server components para datos, client components para interacción local. Formularios RHF/Zod, filtros en URL, validación asíncrona y estados de envío. Sin caché compartida de datos privados. Formularios con borrador, listas con paginación, skeletons, estados vacíos con acción, errores recuperables y confirmaciones de acciones relevantes.

Flujo público: cuenta OTP correo, perfil básico, verificación progresiva; solicitante registra inmueble y documentos privados, presenta y sigue observaciones. Equipo revisa titularidad, tasación, evaluación y aprueba/rechaza; publica ficha minimizada. Inversionista verificado explora, filtra, manifiesta interés e importe; Capital asigna y formaliza tras contratos/evidencia. Seguimiento préstamos, cobros y documentos según relación. Asesores con alta administrativa y acceso a prospectos, créditos y comisiones asignados. Sin contacto directo público, ni cierre por botón de interés.

## 7. Design System

Interno sobrio y claro; portal opción oscura, naranja de marca y tarjetas de oportunidad inspiradas en imagen del propietario. Identidad visual original de Breicorp. Paleta base propuesta: #111827 texto, #FFFFFF superficie, #F5F6F8 fondo, #C64E00 naranja accesible para texto en claro, #FF8A24 acento en oscuro, #101114 fondo oscuro, #24262A tarjeta, #16834B éxito, #B42318 error. Tipografía Inter o sistema (fallback sin descarga durante build), escala 12/14/16/20/24/32 px. Espaciado 4/8/12/16/24/32, radios 8/12/16. Numerales tabulares. Interacciones focus visible, hover, active, disabled, carga y error; animaciones 120–200ms, respetar prefers-reduced-motion. Desktop sidebar, móvil navegación adaptada, tablas con detalle y scroll accesible, formularios de una columna, gráficos con alternativa tabular. Validar contraste y tamaños en Sprint 1 con UI UX Pro Max.

## 8. Authentication & Authorization

Supabase Auth. Público Capital OTP de correo con alta de solicitante/inversionista y perfil dual permitido; identidad progresiva, documento privado y aprobación previa a acciones sensibles. Empleados y asesores por invitación administrativa, recuperación segura y MFA de perfiles privilegiados. Cookies SSR seguras, sesión validada por servidor; sin permisos derivados de metadata modificable por usuario. Denegación por defecto, RLS para lectura/escritura, service key solo backend limitado y auditado. Propietarios con ambas empresas y aprobación individual. Personal por empresa/área/acción; contador por RUC; pasante tareas otorgadas; asesor por asignación; usuario externo por vínculo propio. Acceso a comisión/tasa sensible a nivel de columnas y proyecciones, nunca enviar la tasa de prestatario al inversionista. Verificar RLS, vistas security_invoker, RPC con search_path controlado, Storage privado y URL temporal.

## 9. BUILD ORDER

17 unidades de construcción agrupadas en 15 sprints, cada paso con dependencias, archivos, criterios EARS, comandos, checkpoint y tarea en su épica. Ejecutar en orden, marcar completado solo cuando se verifiquen todos sus criterios. Un commit por paso y etiqueta del checkpoint después de revisión; rollback por revert revisado, nunca sobre base real sin autorización. Estado inicial pending en tasks.json.

| Paso | Sprint | Tarea | Entregable | Épica | Dependencias | Checkpoint |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 1 | E1-T1 | Preparar aplicación web y healthcheck | [01-base](epics/01-base.md) | — | step-01-base |
| 2 | 1 | E1-T2 | Crear empresas y áreas en PostgreSQL | [01-base](epics/01-base.md) | E1-T1 | step-02-db-foundation |
| 3 | 1 | E1-T3 | Identidad, permisos, auditoría y archivos | [01-base](epics/01-base.md) | E1-T2 | step-03-identity |
| 4 | 2 | E2-T1 | Directorio, prospectos y marketing | [02-comercial](epics/02-comercial.md) | E1-T3 | step-04-crm |
| 5 | 3 | E3-T1 | Tesorería, obligaciones y presupuestos | [03-contabilidad](epics/03-contabilidad.md) | E2-T1 | step-05-treasury |
| 6 | 4 | E3-T2 | Contabilidad general multi-RUC | [03-contabilidad](epics/03-contabilidad.md) | E3-T1 | step-06-accounting |
| 7 | 5 | E3-T3 | Libros, impuestos y cierre fiscal | [03-contabilidad](epics/03-contabilidad.md) | E3-T2 | step-07-tax |
| 8 | 6 | E4-T1 | Tarifarios y simulador de hipoteca | [04-capital](epics/04-capital.md) | E3-T1 | step-08-tariffs |
| 9 | 7 | E4-T2 | Expediente, garantía y aprobación | [04-capital](epics/04-capital.md) | E4-T1, E1-T3, E2-T1 | step-09-applications |
| 10 | 8 | E4-T3 | Formalización, aportes y cronogramas | [04-capital](epics/04-capital.md) | E4-T2 | step-10-loans |
| 11 | 9 | E4-T4 | Cobranza, liquidaciones y anticipos | [04-capital](epics/04-capital.md) | E4-T3, E3-T2, E3-T3 | step-11-collections |
| 12 | 10 | E5-T1 | Gestionar SaaS, renovaciones y soporte | [05-servicios](epics/05-servicios.md) | E2-T1, E3-T2 | step-12-saas |
| 13 | 11 | E5-T2 | Proyectos digitales y servicios profesionales | [05-servicios](epics/05-servicios.md) | E2-T1, E3-T2 | step-13-services |
| 14 | 12 | E6-T1 | Portal de Capital e identidad progresiva | [06-portal](epics/06-portal.md) | E4-T4, E1-T3 | step-14-portal |
| 15 | 13 | E6-T2 | Red de oportunidades hipotecarias | [06-portal](epics/06-portal.md) | E6-T1 | step-15-marketplace |
| 16 | 14 | E7-T1 | Reportes, alertas y exportaciones | [07-cierre](epics/07-cierre.md) | E4-T4, E5-T1, E5-T2, E6-T2, E3-T3 | step-16-reports |
| 17 | 15 | E7-T2 | Hardening, pruebas integrales y entrega | [07-cierre](epics/07-cierre.md) | E7-T1 | step-17-release |

Control de paridad: ejecutar todas las pruebas anteriores al cerrar un hito; pruebas de regresión de propiedad, aislamiento y finanzas. Para el arranque leer primero épica 01-base. No migración de datos históricos automatizada; carga manual validada y reconciliación antes de puesta en marcha.

## 10. Environment Setup

Requerir Node/npm indicados, Git, Docker local iniciado y PowerShell 7 o compatible. La plantilla contiene configuraciones completas. Antes de instalar herramientas adicionales, aplicar autorización del propietario. Crear cuentas Supabase y Vercel solo al preparar despliegue. Variables según workspace/.env.example; claves privadas nunca en cliente ni logs; pruebas locales desde .env.test.local generado.

Bootstrap desde la raíz del futuro repositorio (una vez autorizado Sprint 1), repetible y conservador:

```powershell
$bundlePath = Join-Path (Get-Location) 'blueprints/crm-breicorp/workspace'
if (-not (Test-Path -LiteralPath $bundlePath)) { throw 'Plantilla ausente' }
Get-ChildItem -LiteralPath $bundlePath -Force | ForEach-Object {
    $destination = Join-Path (Get-Location) $_.Name
    if (-not (Test-Path -LiteralPath $destination)) {
        Copy-Item -LiteralPath $_.FullName -Destination $destination -Recurse -Force
    }
}
if (-not (Test-Path -LiteralPath '.git')) {
    git init
    if ($LASTEXITCODE -ne 0) { throw 'git init falló' }
}
npm install --no-audit --no-fund
if ($LASTEXITCODE -ne 0) { throw 'npm install falló' }
```

Conservar package-lock.json generado y usar npm ci en CI. Aplicar comandos de pruebas de las épicas, exclusivamente base local para db:reset. En entornos reales usar migraciones revisadas previa autorización.

## 11. Dependencies

Pines y origen en sección 2, manifiesto workspace/package.json, lockfile reproducible en bootstrap. Runtime: Next, React, SDK Supabase, Zod, RHF, Radix/shadcn, TanStack Table, decimal.js, PDF/Excel y Recharts. Dev: TypeScript, ESLint, Tailwind, Vitest, Playwright y Supabase CLI. No ORM adicional: PostgreSQL y migraciones SQL para reglas transaccionales. Mantener versiones controladas mediante PR de actualización con pruebas.

## 12. Deployment Strategy

Vercel comercial y Supabase con plan adecuado, proyectos independientes desarrollo/staging/producción. Usar All Deploy previo a lanzamiento con revisión de acciones. CI npm ci, lint, typecheck, unit/integration/db/E2E, build; preview con datos ficticios; migraciones compatibles y respaldadas antes de release. Dominio a definir por propietario; TLS gestionado. Entorno productivo y DNS bajo aprobación, revisión de región São Paulo, privacidad, copias restaurables de BD y archivos. Rollback de aplicación a release conocida y corrección de datos mediante migración aprobada. Activación de red de oportunidades con validación regulatoria documentada.

## 13. Testing Strategy

Vitest unidad para cálculos y estados; integración PostgreSQL local para transacciones y permisos; pgTAP para FK, RLS y consistencia; Playwright para acceso, doble perfil, publicación y rechazo, interés/asignación, aprobación, pago/adelanto, documentos privados, filtros y responsive. Pruebas de precisión con ejemplo S/50 000, caso sin asesor, dos inversores, pagos parciales y moras, cierre/reversa y doble origen contable; pruebas negativas cross-company, cross-RUC, cross-actor y de fuga de tasa. Concurrencia sobre asignaciones, confirmaciones e idempotencia. Fixtures ficticios, sin credenciales reales. Capturar evidencia y resultados reproducibles. Matriz de 50 RF y criterios en [09-validacion-y-riesgos.md](../../planificacion/09-validacion-y-riesgos.md).

## 14. Security & Secrets

Validación server-side, autorización por recurso, MFA privilegios, protección CSRF y límites de abuso/OTP, detección de archivos, tamaño inicial 25MB, MIME/extensión permitidos y almacenamiento privado con escaneo definido en implementación. Datos sensibles minimizados, cifrado en tránsito, políticas de retención aprobadas, auditoría apend-only, roles separados, registro sin PII ni secretos, monitoreo de incidentes. Restringir datos entre portal y operación; comprobar proyecciones y exportaciones. Revisar normativa de protección de datos y modalidad financiera con responsables antes de producción. No hardcodear secretos ni subir .env. Claves de pruebas solo local.

## 15. Accessibility

WCAG 2.2 AA objetivo; semántica, idioma es-PE, labels, asociación de errores, foco visible y no oculto, navegación teclado, contraste 4.5:1 normal, 3:1 grande, reflow 320px, zoom 200%, dianas 24px mínimo y preferencia 44px táctil, evitar arrastre obligatorio, alternativa textual para gráficos, live regions, autenticación con pegado OTP, respeto a movimiento reducido. Revisar con Playwright y prueba manual en móvil/escritorio, lectores de pantalla y teclado.

## 16. Observability & Cost

Health estable, logs estructurados con request ID y actor no sensible, alertas de errores, latencia y fallos de tareas financieras; medir errores HTTP, p95, crecimiento BD/Storage, ancho de banda, concurrencia, cotas de correo. Panel interno de montos colocados, cartera, mora, adelantos, rentabilidad, comisiones, conversiones, ventas y renovaciones, avance proyectos, caja, presupuestos, obligaciones, libros y estados por empresa/RUC/periodo y fuente verificable. Costos variables de Vercel, Supabase, correo y almacenamiento; cotizar en Sprint 15 y ajustar plan con uso medido, configurar alertas presupuestarias. Coste actual cero de producción durante planificación.

## 17. Model Routing

No hay inferencia de IA como requisito v1. La elección de agentes de desarrollo depende de la tarea y herramientas disponibles. No enviar información real de prestatarios, inversiones ni documentos fiscales a modelos externos. Utilizar fixtures sintéticos para asistencia.

## 18. Skills to Use During Build

The Architect: seguir este paquete y actualizar estado. ECC https://github.com/affaan-m/ecc, Superpowers https://github.com/obra/superpowers y Agent Skills https://github.com/addyosmani/agent-skills durante desarrollo con instalación autorizada. UI UX Pro Max y herramientas frontend para diseño y revisión. Context7 y Spec Kit opcionales cuando aporten verificación de documentación o especificaciones. All Deploy https://github.com/soyenriquerocha/all-deploy en puesta en producción. Aplicar TDD en cálculos y autorización, revisiones por paso. Usar documentación oficial y versiones verificadas cuando cambien.

## 19. Agent Workspace

La carpeta workspace contiene AGENTS.md, CLAUDE.md, reglas de finanzas/seguridad, skill de sprint y configuración de herramientas, además de archivos críticos de ejecución en entorno local. Leer AGENTS y la épica activa, comprobar dependencias, ejecutar las verificaciones y actualizar tasks.json únicamente con evidencia. Proteger credenciales; no tocar producción, actualizar infraestructura o eliminar recursos sin autorización. Mantener código legible y módulos independientes.

## 20. Acceptance Gate, Risks & Decision Log

Dueño aprobó alcance, arquitectura, 15 sprints, registro OTP, verificación progresiva, roles y flujo de red aprobado por Capital, Vercel, Supabase, Next.js y prueba aislada de arranque/migración. Dependen de configuración operativa posterior el tarifario real, datos RUC/régimen, reglas tributarias, plantillas legales, contrato de cobertura principal, permisos nominales, dominio y plan de hosting. Son datos configurables y controles de lanzamiento; no bloquean desarrollo.

Riesgos prioritarios: exposición de márgenes o documentos (RLS, proyecciones, pruebas); sobreasignación (bloqueo y constraints); errores de dinero y libros (Decimal, DB exacta, doble partida, auditoría); cambios fiscales/tarifarios (vigencia/versiones y revisión); adelantos y mora (cuentas de exposición y alertas); modalidad jurídica (activar catálogo real solo con aprobación); pérdida de información (backup/restore comprobado), adopción (carga guiada, capacitación), crecimiento (paginación e índices). Gate final por propietario, responsable contable y Capital con pruebas de negocio, seguridad, recuperación, accesibilidad y operación. Referencias y fuentes en documentación de planificación.

Siguiente entrega: Sprint 1, paso E1-T1 tras autorización de inicio de desarrollo. Arranque conforme sección 10.




