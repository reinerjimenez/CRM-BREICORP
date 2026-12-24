# Plan de desarrollo por sprints — CRM Breicorp

Estado: alcance y arquitectura aprobados. Plan de 15 sprints consolidado en [blueprint definitivo](../blueprints/crm-breicorp/blueprint.md).

## Objetivo y alcance

Construir un CRM corporativo común a Breicorp y Breicorp Capital, con gestión interna, portal hipotecario de Breicorp Capital para solicitantes e inversionistas, accesos de colaboradores y control gerencial y contabilidad general y tributaria de ambas empresas y clientes contables. La implementación sigue los requisitos RF-001 a RF-050 documentados en [02-requerimientos.md](../planificacion/02-requerimientos.md), las [reglas financieras](../planificacion/03-reglas-financiamiento.md), la [propuesta técnica](../planificacion/04-propuesta-arquitectura.md), el [diseño visual](../planificacion/05-diseno-visual.md) y la [especificación contable](../planificacion/10-contabilidad-tributaria.md).

El enfoque será incremental. Cada sprint entregará módulos o flujos completos que puedan verificarse de extremo a extremo en desarrollo o prueba. Se propone un máximo inicial de dos semanas por sprint de ejecución, ajustable según la complejidad, disponibilidad del equipo y resultados de la validación. No se compromete una fecha de producción hasta terminar la especificación y estimar el backlog técnico. El Sprint 0 incluye únicamente planificación y preparación de metodología.

## Hoja de ruta

| Sprint | Objetivo | Entregable verificable | Dependencia | Requisitos principales |
| --- | --- | --- | --- | --- |
| 0 | Especificación y planificación final | Blueprint aprobado, políticas financieras, diseño funcional, modelo de datos, backlog técnico y herramientas de desarrollo preparadas para la ejecución. | Entrevistas e investigación | Todos |
| 1 | Fundamentos, identidad y seguridad | Base del proyecto Next.js, proyecto de prueba en Supabase, empresas, áreas, roles, cuentas, registro público controlado, permisos, auditoría, sistema visual y navegación autenticada. | 0 | RF-001, RF-017, RF-031, RF-035 |
| 2 | CRM comercial y marketing | Directorio de personas y empresas, prospectos, oportunidades, campañas, actividades, responsables y registro manual. | 1 | RF-004, RF-005, RF-018 |
| 3 | Administración financiera | Caja, bancos, cuentas por cobrar/pagar, ingresos, gastos, presupuestos, registros y conciliación básica por empresa. | 1 y 2 | RF-020, base de RF-028 |
| 4 | Contabilidad general multi-RUC | Contribuyentes propios y clientes, PCGE, periodos, partida doble, comprobantes, compras/ventas, conciliación, activos fijos, libros y estados financieros básicos. | 1–3 | RF-036–RF-040, RF-044 |
| 5 | Contabilidad tributaria y cierre | Regímenes configurables, papeles de trabajo, obligaciones, libros electrónicos aplicables, archivos de SIRE/PLE para presentación manual, cierres y constancias. | 4 | RF-036, RF-039–RF-042 |
| 6 | Tarificador y simulador hipotecario | Reglas configurables y versionadas, comisiones, reparto entre participantes, políticas de mora y simulaciones diferenciadas. | 2 y 3 | RF-015, RF-021–RF-026, RF-033 |
| 7 | Precolocación de créditos y expedientes | Solicitudes, inmuebles, titulares, tasaciones, documentación, asesores e inversionistas vinculados, aprobación y formalización. | 2 y 6 | RF-009–RF-011, RF-027, base de RF-029 |
| 8 | Activación de operaciones hipotecarias | Participaciones de inversionistas, condiciones formalizadas, evidencia de desembolso, calendario y devolución del principal. | 3, 6 y 7 | RF-012, RF-013, RF-022, RF-032 |
| 9 | Cobranzas, liquidaciones y recuperaciones | Pagos, distribución, liquidaciones, comisiones, anticipos de intereses y cobertura de principal según contrato, mora y conciliación; mapeo contable. | 3–5 y 8 | RF-014–RF-016, RF-025, RF-026, RF-028, RF-030, RF-033, RF-038, RF-045 |
| 10 | SaaS de facturación | Planes, suscripciones, renovaciones, cobros, soporte y mapeo contable de hechos económicos. | 2–5 | RF-006, RF-038 |
| 11 | Desarrollo digital y servicios profesionales | Cotizaciones, contratos, proyectos, tareas, hitos, entregables, cobros por servicio y mapeo contable. | 2–5 | RF-007, RF-008, RF-038 |
| 12 | Portal operativo de Breicorp Capital | Alta y verificación de solicitantes e inversionistas, solicitudes e inmuebles propios, propuestas autorizadas, operaciones y documentos propios; acceso de colaboradores autorizado. | 1, 7–9 | RF-003, RF-029, RF-034, RF-035, RF-046, RF-047, RF-050 |
| 13 | Red de oportunidades hipotecarias | Fichas, aprobación previa, publicación controlada, interés, asignación de participantes y trazabilidad. Validación en entorno de prueba; activación real condicionada al resultado regulatorio. | 7–9 y 12 | RF-048, RF-049, RF-050 |
| 14 | Reportes y control gerencial | Indicadores por empresa y consolidados, reportes financieros, campañas, morosidad, cartera, inversiones, oportunidades, proyectos y productividad. | 2–13 | RF-002, RF-020, RF-040 |
| 15 | Validación integral y puesta en producción | Pruebas integrales, accesibilidad, rendimiento, respaldo, capacitación, piloto, correcciones y despliegue controlado con All Deploy. | 1–14 | Todos los requisitos incluidos |

RF-019, integraciones automáticas con el SaaS de facturación y WhatsApp, queda fuera del alcance actual por decisión del propietario. La emisión de comprobantes permanece en el SaaS y la contabilidad prepara libros, declaraciones de referencia y archivos para revisión y presentación manual ante SUNAT. Se conserva la carga de datos y movimientos por usuarios autorizados. RF-043 (portal externo de clientes contables) queda retirado por la última instrucción. RF-048 y RF-049 (catálogo e interacción de oportunidades) se incluyen en un sprint específico. Su habilitación real depende de la validación del modelo y del marco aplicable, sin bloquear la validación del CRM interno. Véase [11-portal-hipotecario.md](../planificacion/11-portal-hipotecario.md).

## Hitos de validación

| Hito | Estado esperado |
| --- | --- |
| Fin del Sprint 0 | Documentación completa y aprobada por el propietario. |
| Fin del Sprint 3 | El equipo puede gestionar datos de prueba comerciales y administrativos con permisos aplicados. |
| Fin del Sprint 5 | Contabilidad general y tributaria validada por RUC y periodo con documentos y asientos ficticios; el contador revisa archivos de ejemplo. |
| Fin del Sprint 9 | Simulador y operación hipotecaria de extremo a extremo validados con operaciones ficticias, incluyendo atraso y pago adelantado al inversionista. |
| Fin del Sprint 11 | Flujos operativos de ambas empresas conectados con control financiero y contabilidad, sin registros duplicados. |
| Fin del Sprint 13 | Red de oportunidades verificada con datos de prueba, publicación controlada y aislamiento. Habilitación real conforme a evaluación legal. |
| Fin del Sprint 14 | Portales, métricas y reportes integrados, comprobados por perfil y contribuyente. |
| Fin del Sprint 15 | Aceptación de usuarios, recuperación comprobada y lanzamiento autorizado de los módulos habilitados. |

## Dependencias críticas

- Identidad, permisos y auditoría preceden a los módulos que manejan información personal o financiera.
- Los movimientos financieros y conciliaciones tendrán un mecanismo compartido para evitar registros de pago duplicados por los módulos que usan caja y cuentas bancarias.
- El plan de cuentas, periodos, reglas de reconocimiento, asientos y aislamiento por contribuyente preceden a la emisión de libros y papeles de trabajo tributarios; las operaciones posteriores generan hechos económicos vinculados a ese mecanismo de contabilización.
- La configuración del tarifario precede a la simulación y a la formalización de contratos. Las participaciones confirmadas de inversionistas preceden al calendario y a las liquidaciones.
- Los portales externos consumen información de los módulos operativos ya validados, con comprobaciones independientes de aislamiento de cada cuenta.
- Los reportes se basan en eventos y registros financieros reales del CRM. Las definiciones y fuentes de indicadores deben establecerse antes de desarrollar cada dominio que produce los datos.

Durante los sprints 1–3 se deberán implementar las primeras pruebas de seguridad, cálculos monetarios y transacciones. Se revisarán las reglas de alto impacto antes de avanzar al resto de módulos y se mantendrán pruebas automatizadas durante toda la construcción.

## Forma de trabajo de cada sprint

1. Revisar los requisitos del sprint y su relación con el blueprint. Convertirlos en tareas pequeñas con alcance, dependencias y criterios observables.
2. Consultar documentación de las versiones utilizadas, definir los escenarios de aceptación y preparar los datos de prueba necesarios.
3. Utilizar Superpowers, ECC y Agent Skills en la planificación, pruebas, implementación y revisión; para la interfaz, utilizar las habilidades acordadas en [06-herramientas-desarrollo.md](../planificacion/06-herramientas-desarrollo.md).
4. Construir flujos completos mediante cambios pequeños y verificables. Mantener el control de versiones y actualizar la lista de tareas cuando se cierre cada una con evidencia.
5. Ejecutar comprobaciones funcionales, de autorización, casos límite, validaciones de datos y revisión del código. Para interfaces, revisar escritorio, tablet, teléfono y accesibilidad.
6. Presentar el resultado del sprint, registrar incidencias y ajustar la estimación de los siguientes sprints cuando corresponda, conservando los requisitos aprobados.

## Definición de terminado de cada sprint

- Todos los requisitos incluidos se trazan a funcionalidades y criterios de aceptación verificables.
- Las pruebas unitarias, de integración y de extremo a extremo aplicables al cambio pasan en desarrollo y en el entorno de prueba.
- Las políticas de autorización se prueban con usuarios permitidos y usuarios que deban recibir acceso denegado.
- Las operaciones que registran dinero prueban exactitud, redondeo, concurrencia, repetición de peticiones y corrección mediante movimientos trazables.
- Se valida el comportamiento responsive, errores, estados vacíos y carga en las pantallas incluidas.
- El sistema compila, los cambios están revisados y la documentación de la funcionalidad está actualizada.
- Se entrega al propietario un resumen de resultados, pruebas, decisiones y pendientes relevantes del sprint.

## Estrategia de entrega

Se propone validar primero el CRM interno con datos ficticios y usuarios de prueba. Los portales externos y la operación financiera se habilitarán de forma controlada cuando hayan superado sus pruebas de acceso, cálculos y recuperación. La carga de los primeros datos reales y la activación de tarifas y partidas comerciales serán responsabilidad de los usuarios autorizados a partir de sus documentos y acuerdos vigentes.

El despliegue se realizará con All Deploy después de completar la auditoría, una vista previa funcional, pruebas del sistema, selección de los planes de Supabase y Vercel y aprobación de publicación. El candidato de lanzamiento empleará datos de prueba; los entornos de producción y prueba mantendrán credenciales y bases de datos independientes.

## Backlog y control

La lista de entregables y verificaciones por sprint está en [todo.md](todo.md). Es un backlog preliminar a nivel de funcionalidad. Durante la fase de generación de The Architect se completarán la ruta de implementación, los comandos exactos de verificación, las versiones de dependencias y los archivos de cada paso. Después de la aprobación del blueprint, cada entregable se descompondrá en tareas implementables de una sesión con identificadores, sin cambiar el contenido de negocio acordado, salvo revisión aprobada.

## Decisiones pendientes antes de iniciar Sprint 1

- Completar y aprobar las alternativas de configuración de mora, pagos, gastos, anticipos, evidencias de formalización y distribución entre participantes.
- Aprobar la matriz de permisos y alta de cuentas por perfil, pantallas, procesos y reglas de cada línea de negocio.
- Acordar definición exacta de indicadores, criterios de presupuesto y registros de caja/bancos, documentos y carga manual.
- Establecer los objetivos de capacidad, retención, respaldo, recuperación, presupuesto de servicios y estrategia de puesta en marcha.
- Completar el blueprint autocontenido con un orden de construcción verificable, aplicar la revisión de riesgos de The Architect y obtener aprobación expresa del propietario.

