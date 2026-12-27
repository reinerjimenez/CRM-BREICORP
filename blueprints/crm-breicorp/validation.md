# Verificación del blueprint — Sprint 0

**Resultado: planificación aprobada y verificación técnica aislada superada.**

Verificación de The Architect realizada exclusivamente en una copia temporal, con instalación de paquetes autorizada, Docker y Supabase local en puertos 55321/55322. Los 17 pasos del CRM siguen pendientes de implementación.

| Verificación | Resultado |
| --- | --- |
| Auditoría estructural | 20 secciones, 7 épicas, 17 tareas, 15 sprints. IDs, dependencias, checkpoints, archivos y comandos correspondieron entre los artefactos; cero incidencias detectadas en dichas comprobaciones. |
| Registro de dependencias y lockfile | Pines cotejados en npm. Versiones de paquetes directos coincidentes con el lockfile. |
| Bootstrap repetido | Dos ejecuciones consecutivas correctas. Tras ajustar ESLint se repitió dos veces y la segunda quedó al día. |
| npm run lint; npm run typecheck | Correctos; lint se repitió con el pin definitivo. |
| npm run test:unit -- tests/unit/health.test.ts | 1/1 prueba aprobada. |
| npm run build | Compilación y comprobación TypeScript correctas en la aplicación mínima de prueba. |
| next start y peticiones HTTP | GET /api/health 200 con {"status":"ok"}; POST 405. |
| npm run db:start | Correcto. Supabase PostgreSQL 17 local aplicó la primera migración. |
| npm run db:env | Correcto. Variables locales escritas sin exponer claves. |
| npm run db:reset | Correcto, exclusivamente base ficticia local. Migración reaplicada y seed ejecutado. |
| npm run test:db | PASS, 7/7 pruebas: tablas, RLS, FK y ausencia de lectura anónima en ambas tablas. |

Incidencias resueltas: los plugins ESLint de Next declaraban compatibilidad hasta la línea 9; se comprobó y fijó ESLint 9.39.5, se regeneró el lockfile y lint pasó. Esta línea está marcada como sin soporte por npm; revisar primero en Sprint 1 si existe un conjunto compatible y mantenido o una alternativa actual. La primera ejecución de pgTAP detectó dos aserciones mal formadas. Se corrigieron mediante la firma de tres argumentos de has_table(schema, table, description) y se agregaron dos pruebas de acceso anónimo: 7/7 aprobadas. La CLI avisó que --local de db reset será retirado en la próxima versión mayor; el pin actual lo admite y la restricción de usar solo una instancia local queda explícita.

El código mínimo y migración utilizados para comprobar la viabilidad se ejecutaron fuera del proyecto real. El paquete workspace contiene únicamente configuraciones y material de bootstrap. La verificación todavía no constituye la aceptación de negocio, la carga, seguridad integral ni cumplimiento fiscal/regulatorio: esos resultados pertenecen a los sprints de ejecución y controles de lanzamiento previstos.

## Supabase remoto

El 24 de diciembre de 2026 se confirmó por MCP que el proyecto CRM-BREICORP estaba activo y sin tablas ni migraciones. Con autorización del propietario se aplicó foundation_companies_departments. Supabase registra la migración 20261224203041 y muestra public.companies y public.departments con RLS activo. Una consulta de permisos confirmó que anon y authenticated no pueden leer ninguna tabla. La FK de departments.company_id referencia companies.id. La prueba directa de INSERT inválido no se ejecutó en la base alojada porque la revisión de autorización la rechazó. La FK y el comportamiento de rechazo se comprobaron en el PostgreSQL local ficticio durante Sprint 0.

## E1-T3 — Identidad verificada localmente

Supabase local aplicó `20261225100000_identity_access_documents.sql` después de la fundación. `npm run db:reset` y `npm run test:db` pasaron; pgTAP aprobó 30/30 aserciones de RLS por empresa, RUC y expediente, alcance global del propietario, revocaciones y auditoría. Pasaron `npm run lint`, `npm run typecheck`, build, 5 pruebas de identidad/invitación y un smoke test real de Auth local que inició sesión, habilitó TOTP y limpió el factor de prueba. El administrador invitado está implementado con autorización y auditoría. No se escribió en la base alojada.

Se habilitaron `auth.mfa.totp.enroll_enabled` y `verify_enabled` en configuración local; los valores predeterminados de Supabase CLI estaban desactivados. Se creó `superadmin@breicorp.local` únicamente en Supabase local mediante `scripts/bootstrap-local-admin.mjs`. El archivo `.env.local` que contiene la clave local está ignorado por Git.

## E2-T1 — Verificado localmente

Se añadió `20261225103000_crm_directory_leads_marketing.sql`: directorio, campañas, prospectos, oportunidades, actividades y contratos, con RLS por empresa, responsable, RUC/relación cuando aplique. La función transaccional `create_prospect` normaliza el documento y vincula persona, responsable, oportunidad e historial. Al pasar la oportunidad a `won`, un trigger preserva campaña, responsable e historial y crea el contrato.

Verificación local: `npm run db:reset` y `npm run test:db` pasaron (53/53 pgTAP); `npm run test:unit -- tests/integration/crm.test.ts` pasó 4/4; lint, typecheck y build pasaron. La UI cubre alta/listado de prospectos, etapas, campañas y seguimientos. Se verificó documento duplicado normalizado, contrato ganado preservando campaña/responsable/historial y denegación a usuario no asignado. E2-T1 completada; sin escrituras alojadas.

## E3-T1 — Tesorería verificada localmente

Se aplicó `20261225110000_treasury_cash_obligations_budgets.sql` en Supabase local. `npm run test:db` pasó 75/75 pgTAP; probó idempotencia, actualización atómica de saldos, ambos extremos de transferencias propias, asignaciones parciales y ejecución presupuestaria que excluye transferencias. Las acciones de movimientos y formularios pasaron dentro de 11 pruebas unitarias del conjunto identity/CRM/treasury. También pasaron lint, typecheck y build. E3-T1 completada; no hubo escrituras alojadas.

## Estabilización previa a E3-T2

La migración local 20261225152950 agrega políticas restrictivas para cuentas revocadas en CRM y documentos, serializa asignaciones por operación y calcula la ejecución presupuestaria por empresa, categoría y periodo de Lima. Finanzas consume esa vista. Se añadió el desafío de un autenticador existente, el requisito AAL2 para invitaciones y la paginación con filtros de empresa y etapa en Comercial. Se retiraron los enlaces a módulos aún sin ruta.

Verificación local: migración incremental aplicada sin reset, 76 aserciones pgTAP aprobadas, 12 pruebas Vitest aprobadas, lint y build con comprobación TypeScript aprobados. Quedan pendientes el aislamiento por área, la revisión completa de operaciones privilegiadas, las pruebas MFA en navegador y de concurrencia, el detalle e historial comercial, las funciones restantes de tesorería y los checkpoints. E3-T2 permanece pendiente.

### Departamentos y obligaciones

La migración 20261225153519 se aplicó al Supabase local sin reset. Una membresía por departamento ya no concede permisos de toda la empresa. La lectura del catálogo queda limitada al departamento asignado y la FK compuesta exige que empresa y departamento coincidan. Los recursos de negocio sin departamento permanecen reservados al alcance correspondiente de empresa, RUC o recurso.

Se habilitó el alta idempotente de obligaciones con auditoría y una pantalla para consultar saldos pendientes y aplicar parcialmente movimientos. Pasaron 82 aserciones pgTAP con datos ficticios, 12 pruebas Vitest, lint y build con TypeScript. Quedan pendientes la cobertura por departamento de los recursos de negocio, los restantes flujos de tesorería y las pruebas de navegador y concurrencia. E3-T2 sigue pendiente.

### Controles de tesorería

La migración 20261225153747 se aplicó al Supabase local. Las cuentas nuevas quedan pendientes hasta aprobar su saldo inicial. Los reversos restauran saldos y referencian la operación original, con registro de auditoría y bloqueo de duplicados. Se rechaza revertir movimientos con asignaciones vigentes. La conciliación manual conserva referencia, saldo del extracto y saldo interno al registrar el control. Las cuentas clasifican fondos propios, de terceros o anticipos. Se bloquean transferencias entre clases y la ejecución presupuestaria usa fondos propios.

Pasaron 92 aserciones pgTAP con datos ficticios, 12 pruebas Vitest, lint y build con TypeScript. Pendientes la prueba de los formularios en navegador, concurrencia con dos sesiones, conciliación por partida y gestión de la devolución o aplicación de anticipos. Las cuentas existentes conservan la clasificación inicial propia y no se certificó su saldo histórico. E3-T2 sigue pendiente.

## Validación final pendiente

Se amplió la autorización MFA del layout a miembros con permisos finance.write y crm.manage. La conciliación bancaria ahora tiene correspondencia individual por movimiento, con importe exacto y referencia única. Añadí tests/e2e/security.spec.ts para health, redirecciones internas y formulario de acceso, pero Playwright no pudo iniciar porque otro servidor Next.js ya estaba activo en el repositorio. No se cerró ese proceso. La conciliación quedó verificada con 95 aserciones pgTAP, además de 12 Vitest, lint y build.

El sprint sigue abierto. La devolución y aplicación de anticipos todavía no está implementada. Tampoco se han ejecutado las pruebas MFA en navegador ni las dos sesiones concurrentes. Las membresías departamentales limitan el catálogo de departamentos, mientras CRM, finanzas y documentos aún usan el alcance por empresa/RUC/recurso sin una dimensión departamento en cada registro. No se inicia E3-T2.

## Anticipos y estado previo a E3-T2

La migración 20261225154721 implementa anticipos recuperables. El desembolso registra una salida en la cuenta clasificada como advance y crea una cuenta por cobrar ligada al mismo anticipo. La recuperación registra el ingreso una sola vez y una asignación parcial reduce la deuda pendiente. La vista muestra el pendiente recuperable. La prueba local total pasó 102/102 aserciones pgTAP. Vitest pasó 12/12, lint, typecheck, build y git diff --check pasaron.

La suite Playwright se pudo iniciar en Chrome del sistema con una carpeta de build aislada, pero la navegación quedó sin respuesta y se interrumpió. Por tanto las comprobaciones de navegador no están aprobadas. Las pruebas concurrentes de dos sesiones tampoco se ejecutaron. La autorización por departamento sigue limitada al catálogo de departamentos. Los registros operativos actuales no tienen departamento y sus formularios/RPC no permiten asignarlo. No se debe habilitar acceso departamental a esas operaciones hasta incorporar el alcance a cada registro y probarlo.

E3-T2 permanece pendiente. El sprint no está aceptado hasta verificar navegador, concurrencia y alcance de departamento en los recursos operativos.

## Puerta de estabilización cerrada

Se implementaron cuentas pendientes de aprobación inicial, reversos trazables, conciliación manual por movimiento bancario, separación de fondos propios/terceros/anticipos y anticipos recuperables con obligación por cobrar. Se agregó asignación de recursos por departamento en Configuración y políticas de lectura para CRM, documentos y tesorería. El layout exige AAL2 para permisos de identidad, CRM y finanzas privilegiados.

Verificación final local: 107/107 pgTAP, 12/12 Vitest, 3/3 pruebas Playwright en Chrome contra el servidor de producción, y la prueba reproducible de concurrencia con dos sesiones. La concurrencia confirmó una asignación de 80 sobre una operación de 100 y rechazó la segunda. Las fixtures concurrentes se limpiaron. Lint, typecheck, build y git diff --check pasaron. E3-T2 permanece pendiente y no se inició.

## E3-T2 — Primera implementación local

Se creó con Supabase CLI y aplicó solo en Supabase local la migración `20261225162403_accounting_general_multi_ruc.sql`. Añade contribuyentes internos por RUC, versiones del PCGE, cuentas, periodos, asientos y líneas, mapeo de gastos/ingresos de tesorería, activos fijos y preparación de depreciación lineal. Las RPC validan permiso `accounting.write` por empresa/RUC, MFA AAL2, periodo abierto, origen único, clave idempotente y auditoría. La depreciación produce un asiento balanceado en borrador para revisión. Las lecturas usan RLS por `accounting.read` y RUC.

Verificaciones reales locales: `npm.cmd run test:db` pasó 128/128 aserciones pgTAP en cinco archivos; `npm.cmd run test:unit` pasó 15/15; lint, typecheck y build pasaron; `git diff --check` no reportó errores. El build generó solo rutas que ya existían, así que las acciones de contabilidad aún no tienen pantalla interna.

E3-T2 sigue pendiente. Esta rebanada cubre los tres criterios de aceptación comprobados, pero todavía faltan la administración interna de RUC/PCGE/periodos/mapeos/activos, dimensiones y saldos iniciales, comprobantes, ajustes y reversos, conciliación contable, provisiones y consultas del diario/mayor/balance/estados. No se actualizó `tasks.json` ni se inició E3-T3. No se ejecutó reset ni hubo acceso o escritura a Supabase alojado.

### Ampliación de E3-T2 — validación local bloqueada

Se añadieron la ruta interna `/contabilidad`, captura de compras/ventas para revisión, borradores de ajuste y provisión, confirmación y reverso de asientos, cierre de periodo, dimensiones y vistas de diario, mayor, balance de comprobación y estados por cuenta. Las vistas usan `security_invoker` y las lecturas conservan RLS por RUC. La regla lineal solo se configura con parámetros del activo ficticio; el repositorio indica que el método/regla real debe aprobarlo contabilidad.

Tras estos cambios, Vitest pasó 17/17, lint, typecheck, build y `git diff --check` pasaron. La migración nueva `20261225205432_accounting_reports_dimensions_documents.sql` y las pruebas pgTAP ampliadas están pendientes de ejecución: Supabase local se detuvo y Docker no está disponible. Auto-review rechazó iniciar Docker Desktop por tratarse de una modificación de infraestructura fuera de la autorización actual. No se rodeó ese rechazo. E3-T2 conserva estado pendiente hasta aplicar la migración y pasar la suite local completa; `tasks.json` no se cambió.

### Consulta de periodos y verificación de la ampliación

La migración de la ampliación se aplicó en Supabase local sin reset. El balance toma sus líneas de los asientos contabilizados y conserva cuentas históricas cuando cambia el plan. Contabilidad permite seleccionar un RUC y periodo, incluso cerrado, consultar las líneas de cada asiento y ver el mayor, el balance de comprobación y los saldos por tipo de cuenta. El menú reconoce asignaciones de lectura por RUC y la preparación de depreciación vuelve al periodo seleccionado.

La suite local pasó 151/151 aserciones pgTAP, incluidas las comprobaciones de mayor y balance después del cierre y aislamiento de reportes por RUC. Vitest pasó 18/18. El reverso de depreciación queda pendiente de un flujo que actualice también el acumulado del activo. E3-T2 permanece pendiente por la administración de catálogos, apertura contable y finalización de los flujos de comprobantes y conciliación. No se inició E3-T3.

### Configuración y apertura contable

`/contabilidad/configuracion` permite dar de alta RUC propios y de clientes, crear versiones del plan con referencia y vigencia, registrar cuentas, abrir periodos, definir mapeos de tesorería y dar de alta activos fijos. Desde la misma pantalla se puede preparar un asiento de apertura de hasta ocho líneas para revisar en el diario. La base exige AAL2 y permisos por empresa y RUC, bloquea periodos y planes superpuestos, verifica el ámbito y vigencia de las cuentas y permite una sola apertura por periodo. La tesorería propia no se contabiliza en RUC de clientes.

La migración `20261225221351_accounting_setup.sql` se aplicó a Supabase local. Pasaron 167/167 aserciones pgTAP, 18/18 pruebas Vitest, lint de PostgreSQL, lint de la aplicación, typecheck, build y `git diff --check`. Quedan pendientes la prueba autenticada de las pantallas en navegador, la administración de dimensiones, la revisión y vinculación de comprobantes, la conciliación operativa y el reverso de depreciación. E3-T2 sigue abierto.

### Comprobantes y conciliación contable

Contabilidad recibe comprobantes PEN con base y tributo declarado. El equipo puede revisar, observar con motivo y aceptar el comprobante antes de preparar un asiento vinculado. PostgreSQL obtiene los importes desde el documento y deja un borrador con el importe balanceado. La conciliación cruza una partida de extracto ya verificada en Tesorería con el asiento contabilizado de su propia operación. Ambos flujos registran auditoría y conservan el mismo resultado ante un reintento compatible.

La migración `20261225223051_accounting_document_review_reconciliation.sql` se aplicó exclusivamente a Supabase local. Pasaron 183/183 aserciones pgTAP, 19/19 pruebas Vitest, lint de PostgreSQL y de la aplicación, build y typecheck. Queda pendiente la verificación autenticada en navegador. E3-T2 sigue abierta por la administración de dimensiones, los reversos de depreciación y las limitaciones de registro de comprobantes, incluida la identificación de duplicados por emisor y el tratamiento de moneda extranjera.

### Dimensiones, moneda extranjera e historial de cierres

Configuración contable permite crear dimensiones y sus valores por RUC. Un ajuste puede registrar un valor en sus dos líneas y el libro mayor permite consultarlo por dimensión. En compras, la identidad del comprobante incorpora al emisor y normaliza el tipo, la serie y el número. El CRM registra comprobantes en PEN, USD y EUR y usa el tipo de cambio ingresado para preparar el asiento en soles. El redondeo de la conversión mantiene el asiento equilibrado.

El reverso de una depreciación en un periodo abierto registra el asiento inverso y resta el importe exacto del acumulado del activo. El balance de un periodo cerrado permanece intacto. Cada cierre conserva una copia del balance de comprobación y la reapertura exige permiso de administración, permiso de escritura contable, AAL2 y un motivo auditado.

Las migraciones `20261225223756_accounting_dimensions_currency_depreciation.sql` y `20261225224216_accounting_period_close_history.sql` se aplicaron en Supabase local. Pasaron 207/207 aserciones pgTAP, 19/19 pruebas Vitest, 4/4 pruebas Playwright en Chrome, lint de PostgreSQL y de la aplicación, build y typecheck. Playwright verificó el acceso público y las redirecciones de rutas internas sin sesión. Quedan pendientes la prueba de los flujos con una sesión autenticada, el registro específico de planillas e inventario desde la interfaz y la aprobación contable de las reglas de depreciación para datos reales. E3-T2 permanece abierta.

### Prueba autenticada en navegador y corrección CRM — 2026-12-25

En Brave, con la sesión local del usuario, `/comercial` mostraba el error de consulta de prospectos. Se encontró que la consulta PostgREST embebía `opportunities` sin indicar una clave foránea, aunque el esquema tiene `opportunities_prospect_id_fkey` y `opportunities_prospect_id_company_id_fkey`. Se actualizó `src/app/(internal)/comercial/page.tsx` para seleccionar la relación por `opportunities_prospect_id_fkey`, también en el filtro por etapa.

Tras la corrección, la pantalla comercial y el filtro por etapa cargaron el estado vacío esperado, sin error. La consulta local de solo lectura confirmó 0 prospectos, 0 personas y 0 oportunidades; no se crearon registros. También se abrieron Contabilidad, Finanzas, Obligaciones y Controles de tesorería. Contabilidad indica que no hay RUC contables asignados; las páginas financieras muestran formularios sin registros y no se enviaron operaciones.

Verificaciones: `npm.cmd run test:unit` 19/19; `npm.cmd run lint` y `npm.cmd run typecheck` pasaron. La suite mostró una advertencia existente de Vite sobre `configLoader: 'native'`. No se evaluaron errores de consola porque la sesión de Brave no expone DevTools en esta conexión. E3-T2 permanece abierta.
## Cierre de E3-T2 — 2026-12-25

E3-T2 queda completada conforme a sus tres criterios de aceptación. `npm.cmd run test:db` pasó en el Supabase local sin reset: 5 archivos, 207/207 pruebas pgTAP, incluido `0005-accounting.test.sql`. Las verificaciones previas del código pasaron: 19/19 Vitest, lint y typecheck. La prueba autenticada de navegador confirmó Contabilidad disponible, pero sin RUC asignados no se pudo recorrer un asiento real desde UI; no se escribieron datos de negocio. Los flujos del criterio se verificaron con fixtures ficticias en pgTAP. `tasks.json` marca E3-T2 como `done`; E3-T3 queda como la siguiente tarea pendiente.
## Cierre de E3-T3 — 2026-12-25

Se agregaron seis migraciones fiscales, incluida `20261225234613_tax_regimes_and_format_governance.sql`. `/contabilidad/tributario` permite registrar régimen por RUC y vigencia, vincular reglas al régimen, someter ambos a aprobación independiente y calcular papeles de trabajo solo con configuraciones aprobadas. Los formatos de libros se versionan con columnas y fuente, quedan en borrador hasta aprobación independiente y generan CSV desde el mayor de periodos cerrados. La exportación usa el formato aprobado, conserva el identificador del asiento por fila y protege celdas CSV. Presentaciones y pagos requieren referencias manuales; el sistema no infiere estado presentado sin evidencia.

`npm.cmd run test:db` pasó 240/240 aserciones pgTAP en siete archivos; `npm.cmd run test:unit` pasó 24/24; `npm.cmd run typecheck`, `npm.cmd run lint` y `npm.cmd run build` finalizaron con código 0. La migración se aplicó al Supabase local sin reset. El usuario autenticado disponible no tiene RUC contables asignados, así que no se hicieron escrituras de negocio desde el navegador. No hay tasas ni reglas fiscales reales precargadas. Cada RUC deberá cargar sus fuentes y su configuración; las columnas oficiales SIRE/PLE requieren registrar y aprobar la versión cuya referencia haya verificado contabilidad. `supabase db lint` conserva el fallo previo ajeno a estas migraciones en `extensions.apply_pg_net_grants` por ausencia de `extensions.grant_pg_net_api_access`.

E3-T3 queda completada según sus criterios de aceptación y `tasks.json` la marca `done`. No se ejecutó `db:reset`, porque borra la base local; se aplicaron migraciones pendientes incrementalmente y se ejecutaron las pruebas en la base local aislada.
## Cierre de E4-T1 — 2026-12-25

Se aplicó localmente `20261225235900_capital_tariffs_simulator.sql`. `/capital/simulador` permite guardar tarifas versionadas en borrador, aprobar con una segunda persona, bloquear rangos de monto/fecha superpuestos y simular solo con una versión aprobada. La simulación conserva el ID de tarifa y el desglose calculado, reparte interés y comisiones, transfiere la comisión del asesor a Breicorp cuando no hay asesor y genera PDF separado para prestatario, inversionista y equipo interno; el desglose interno exige `capital.manage` y MFA AAL2. El rol de superadministrador local incluye permisos de lectura y gestión de Capital en el bootstrap.

Verificaciones: `npm.cmd run test:db` pasó 253/253 aserciones en ocho archivos; Vitest pasó 30/30; typecheck, lint y build pasaron. Las pruebas focales de simulación y acciones pasaron 6/6. El tarifario permanece vacío por diseño; el ejemplo S/ 50 000 se probó únicamente con fixtures ficticias. No se ejecutó reset de base.
## Cierre de E4-T2 — 2026-12-26

Se aplicaron cuatro migraciones locales para expedientes, garantías/tasaciones, copropietarios, requisitos documentales, observaciones internas, asesores e inversionistas, propuestas versionadas, revisión documental y conformidad de titulares. `/capital/expedientes` permite abrir expedientes, cargar PDF/PNG/JPG privados, revisar evidencias, registrar conformidad, crear propuestas desde una simulación existente y aprobar con una segunda persona autorizada. La formalización se bloquea mientras haya documentos obligatorios pendientes u observados o falte evidencia aceptada de cualquier titular. El acceso a documentos usa RLS por expediente.

`npm.cmd run test:db` pasó 272/272 aserciones pgTAP en nueve archivos; Vitest pasó 32/32; typecheck, lint y build pasaron. La ruta `/capital/expedientes` se generó en el build. Las pruebas usan expedientes y documentos ficticios; no se cargaron datos reales y no se ejecutó reset. El límite de carga por archivo es 900 KB para respetar el límite vigente de Server Actions.

E4-T2 queda cerrada conforme a sus criterios; `tasks.json` y el checklist del epic la marcan `done`.

## Cierre de E4-T3 — 2026-12-26

Se añadió y aplicó en Supabase local `20261226004000_loans_funding_schedules.sql`. La ruta `/capital/creditos` permite crear contratos desde propuestas aprobadas de expedientes formalizados, guardar aportaciones por inversionista, registrar evidencia del desembolso, solicitar revisión por otra persona autorizada y activar el préstamo cuando la suma aportada y el desembolso verificado cubren exactamente el principal. Al activarse, guarda la instantánea contractual, calcula los derechos por aportante, fija los intereses mensuales, agenda vencimientos con ajuste a fin de mes y asigna la devolución del principal a cada aportante en la última cuota. Reintentar la misma activación conserva el calendario; cambiar el primer vencimiento de un contrato activo se rechaza.

Las pruebas SQL comprobaron aportes de S/ 30 000 y S/ 20 000 al 4 % (derechos mensuales de S/ 1 200 y S/ 800), interés mensual deudor de S/ 2 500, principal final de S/ 50 000, margen mensual de S/ 500 y estabilidad de la propuesta ante un tarifario posterior. `npm.cmd run test:db` pasó 292/292 aserciones en diez archivos; `npm.cmd run test:unit` pasó 38/38; typecheck, lint y build finalizaron con código 0. El build incluye `/capital/creditos`. No se ejecutó reset ni se escribieron datos de negocio reales.

E4-T3 queda completada según sus criterios; `tasks.json` y el checklist del epic la marcan `done`. E4-T4 es la siguiente tarea pendiente.


## Cierre de E4-T4 - 2026-12-26

Se implemento la cobranza manual de contratos activos en `/capital/cobranzas`: distribucion de una sola operacion de caja, anticipos recuperables, adelanto de principal bajo cobertura y revision independiente, prorrogas, cargos versionados de mora/prorroga/prepago y reverso compensatorio auditable. Las acciones requieren permisos y MFA AAL2; los cobros son idempotentes y serializan los cambios del cronograma.

Verificacion local: pgTAP 332/332 en 12 archivos; Vitest 46/46; typecheck, lint y build finalizaron con codigo 0; `git diff --check` paso. Se usaron fixtures ficticias y no se ejecuto `db:reset`. El navegador no estuvo disponible para revision autenticada en vivo. E4-T4 queda completada segun sus tres criterios automatizados. No se activaron transferencias bancarias automaticas. La contabilizacion continua dependiendo de los mapeos de eventos y cuentas configurados.

## Cierre de E5-T1 - 2026-12-26

Se aplicaron incrementalmente `20261226006000_saas_subscriptions_support.sql` y `20261226006100_saas_customer_person_fix.sql` en Supabase local. `/saas` administra planes y versiones, formaliza suscripciones desde contratos ganados, conserva condiciones por periodo, renueva con obligaci?n vinculada, registra pagos en una operaci?n de Tesorer?a y mantiene tickets con responsable e historial. Las operaciones requieren permisos y AAL2; el CRM no sincroniza estado con el SaaS facturador.

Verificaci?n: pgTAP 368/368 en 12 archivos; Vitest 55/55 en 13 archivos; typecheck, lint, build y `git diff --check` pasaron. La ruta `/saas` se incluy? en el build. Las pruebas usaron fixtures ficticias, se aplicaron migraciones sin reset y no se registraron datos reales.

E5-T1 queda completada y `tasks.json` la marca `done`. E5-T2 queda como la tarea siguiente y est? iniciada.


## Cierre de E5-T2 - 2026-12-26

Se aplico incrementalmente la migracion 20261226006200_projects_services.sql en Supabase local, sin db:reset. Las rutas /proyectos y /servicios incluyen cotizaciones con cobro unico, recurrente o por hitos, aprobacion con contrato/caso y obligaciones, seguimiento de hitos/tareas/entregables/cambios de alcance, pagos vinculados a Tesoreria e historial. RLS y las acciones validan permisos, MFA y alcance de empresa/departamento.

Verificacion final: pgTAP 386/386 en 13 archivos; Vitest 60/60 en 14 archivos; typecheck, lint y build finalizaron con codigo 0. El build incluye /proyectos y /servicios. E5-T2 queda cerrada; E6-T1 queda como etapa siguiente en curso.

## Cierre de E6-T1 - 2026-12-26

Se aplicaron incrementalmente en Supabase local `20261226007000_capital_portal_identity_requests.sql` y `20261226007100_fix_capital_portal_contract_rls.sql`, sin `db:reset`. El portal incluye registro por contacto verificado, identidad progresiva, evidencia privada, revision independiente, solicitudes que pasan a evaluacion interna y vistas de datos propios. `/capital/comisiones` consulta la comision guardada en propuestas aprobadas de expedientes cuyo `assigned_to` coincide con el usuario; la muestra como importe contractual de referencia, no como liquidacion.

Verificacion final: pgTAP 405/405 en 14 archivos; Vitest 64/64 en 15 archivos; typecheck, lint y build finalizaron con codigo 0. Playwright paso 6/6 casos con codigo 0 al reutilizar un servidor de prueba ya iniciado; la ruta de comisiones se incluyo en la comprobacion anonima. No se uso `db:reset`.

E6-T1 queda completada en `tasks.json`. E6-T2 queda como siguiente etapa.


## Avance de E6-T2 - 2026-12-26

Se implementaron la ficha interna y sus versiones publicas sanitizadas, revision independiente, activacion documentada con segunda persona/MFA, catalogo deshabilitado por defecto, intereses no vinculantes y propuestas de asignacion con aprobacion independiente y bloqueo por oportunidad. La consulta externa usa un RPC de proyeccion publica; las tablas base permanecen bajo permisos internos. La suma de asignaciones aprobadas se compara dentro de la transaccion contra el objetivo y la moneda queda fija entre versiones.

Verificacion de codigo: Vitest 69/69 en 16 archivos; typecheck, lint y build finalizaron con codigo 0. Playwright paso 6/6 con codigo 0, incluidas las redirecciones anonimas de `/capital/oportunidades` y `/portal/capital/oportunidades`. `supabase/tests/0018-capital-marketplace.test.sql` contiene 26 aserciones de pgTAP, pero la migracion `20261226008000_capital_opportunity_marketplace.sql` todavia no se aplica ni se ejecuta contra la base. E6-T2 sigue `in_progress` pendiente de autorizacion especifica de base y pgTAP.


Actualizacion E6-T2 (2026-12-26): autorizada y aplicada incrementalmente la migracion 20261226008000_capital_opportunity_marketplace.sql en Supabase local 127.0.0.1:55322, sin db:reset. La suite pgTAP completa paso: 431/431 pruebas en 15 archivos, incluida 0018-capital-marketplace.test.sql (26/26). Se corrigieron dos expectativas del fixture: el usuario inversionista lee el catalogo por RPC publico y no desde la tabla interna; el flujo registra nueve eventos. E6-T2 queda done en tasks.json.


## Avance de E7-T1 - 2026-12-26

Se incorporo /reportes con filtros por periodo, empresa, area y RUC propio; consolidacion contable desde asientos contabilizados y margen propio de cobranza Capital. Excluye de ingresos los cobros de terceros, liquidaciones a inversionistas y recuperaciones de anticipos. Cartera, aportes y anticipos se presentan por PEN/USD. Los archivos Excel y PDF reutilizan los mismos filtros y datos autorizados; alertas derivadas de obligaciones, tareas y renovaciones solo incluyen responsables propios y deduplican por fuente/id. API usa sesion Supabase del usuario, MFA AAL2 y Cache-Control: private, no-store; no hay cach� compartida.

Verificacion de codigo: Vitest 72/72; typecheck, lint y build finalizaron con codigo 0. El build genero /reportes y /api/reports/[report]. El caso E2E anonimo imprimio aprobado, pero Playwright no cerro y se interrumpio, por lo que no se marca como suite completada. La migracion 20261226200726_reports_alerts_indexes.sql y pgTAP 019-reports-alerts.test.sql estan preparados, sin aplicar ni ejecutar: falta autorizacion especifica de base para E7-T1.


Cierre E7-T1 (2026-12-26): la migracion 20261226200726_reports_alerts_indexes.sql se aplico incrementalmente a Supabase local 127.0.0.1:55322, sin reset. pgTAP paso 436/436 en 16 archivos; 0019-reports-alerts.test.sql verifico cinco aserciones. Vitest paso 73/73; typecheck, lint y build finalizaron con codigo 0. La prueba de exportacion comprobo el libro Excel con filtros aplicados, hojas agregadas y PDF valido. El caso Playwright anonimo mostro aprobado, aunque el runner no cerro y se interrumpio; no se declara suite E2E completa. E7-T1 queda done en tasks.json.

## Avance de E7-T2 - 2026-12-26

Se agregaron cabeceras HTTP de seguridad, regresiones de acceso/MFA, prueba E2E con dos cuentas locales generadas para verificar aislamiento de documentos, rutas anonimas, controles por teclado, etiquetas y viewport. Se crearon manuales de operacion, rollback, restauracion y accesibilidad; un workflow de CI por entornos aislados; un ejercicio local de restauracion de PostgreSQL y Storage privado; y un workload local con 10 000 personas, 100 000 actividades y 50 sesiones. El workload limpio elimino las cuentas y filas temporales. La restauracion temporal valido SHA-256, concilio debitos/creditos ficticios y elimino la base y el bucket desechables.

Verificaciones: pgTAP 436/436 en 16 archivos sin reset; Vitest 76/76; typecheck, lint y build pasaron. Las 11 pruebas E2E imprimieron resultado `ok`, incluida la prueba de cuentas separadas, pero el proceso Playwright en Windows no termino y se interrumpio; no se declara el comando E2E con codigo 0. El benchmark local registro p95 7.8 s en el workload de consulta por empresa/fecha; el dato incluye la sobrecarga de 50 procesos psql lanzados por Docker y no constituye un SLA de produccion.

`npm audit --audit-level=high` detecto inicialmente `unzipper` y `uuid` vulnerables en la cadena de ExcelJS. Con autorizacion del usuario se aplicaron overrides a `unzipper@0.12.5` y `uuid@11.1.1`, sin cambiar ExcelJS; auditoria final: cero vulnerabilidades. `serverExternalPackages` mantiene ExcelJS fuera del bundle de Turbopack y el build final paso.

La ejecucion GitHub Actions `52138601311`, sobre `ed202a1`, termino con calidad, base de datos y E2E en verde. CI instaló dependencias con `npm ci`, aplicó las migraciones en Supabase aislado, pasó pgTAP sin reset, verificó restauración de PostgreSQL y Storage privado y cerró la suite Playwright con código 0. Durante esta revisión se corrigieron cuatro migraciones que repetían políticas o intentaban reaplicar ajustes ya presentes; la secuencia completa pasó desde una base limpia en CI. La comprobación local adicional de pgTAP también pasó: 436/436 en 16 archivos.

E7-T2 queda `done` según sus tres criterios de aceptación: E2E aislado pasó en CI; restauración y conciliación verificaron integridad; y el candidato conserva catálogo deshabilitado, sin datos reales ni secretos detectados. La revisión manual WCAG 2.2 AA continúa como puerta antes de publicación, no como conformidad declarada. Sigue pendiente revisar visualmente contraste en todos los estados, zoom/reflow, lector de pantalla, tablas/gráficos, diálogos y navegación autenticada, registrando navegador, lector, hallazgos y remediaciones según `docs/operacion/accesibilidad.md`. El PR #1 permanece abierto en borrador; no se hizo merge ni despliegue.
