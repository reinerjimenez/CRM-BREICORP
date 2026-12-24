# CRM Breicorp — Criterios de aceptación, riesgos y decisiones

Estado: matriz preliminar de validación de The Architect (Gate A y Gate B en preparación). Se consolidará después de responder las decisiones críticas y aprobar el diseño; aún no constituye el blueprint definitivo.

## 1. Criterios funcionales de aceptación (EARS)

Se utilizará el formato «CUANDO ocurra el disparador, EL SISTEMA DEBERÁ producir el resultado observable». Cada criterio queda vinculado al sprint y al escenario de verificación que se precisará en el orden de construcción.

| Requisito | Criterio de aceptación | Sprint |
| --- | --- | --- |
| RF-001 | CUANDO el propietario autorizado seleccione cualquiera de las dos empresas, EL SISTEMA DEBERÁ obtener los módulos y datos de esa empresa y permitir una vista consolidada con permiso. | 1 |
| RF-002 | CUANDO gerencia filtre un periodo y ámbito, EL SISTEMA DEBERÁ mostrar indicadores calculados con los registros autorizados y permitir comprobar sus cifras en los listados de origen. | 14 |
| RF-003 | CUANDO un solicitante, prestatario o inversionista de Capital inicie sesión, EL SISTEMA DEBERÁ mostrar sus solicitudes, contratos, pagos, estados y documentos autorizados. | 12 |
| RF-004 | CUANDO un trabajador autorizado registre una persona con un documento de identificación ya existente, EL SISTEMA DEBERÁ presentar la coincidencia y permitir vincular la relación autorizada sin crear un duplicado inadvertido. | 2 |
| RF-005 | CUANDO una oportunidad cambie de estado, EL SISTEMA DEBERÁ guardar estado, responsable, fecha y motivo aplicable; si se convierte en contratación, vincular el recurso creado. | 2 |
| RF-006 | CUANDO se registre una suscripción o renovación del SaaS, EL SISTEMA DEBERÁ conservar las condiciones acordadas, fechas, obligación de cobro e historial de pagos y soporte asociados. | 10 |
| RF-007 | CUANDO se apruebe un proyecto digital, EL SISTEMA DEBERÁ permitir gestionar contrato, tareas, hitos, entregables y cobros, manteniendo su avance verificable. | 11 |
| RF-008 | CUANDO un servicio profesional se contrate, EL SISTEMA DEBERÁ asociar responsable, contrato, ejecución, documentos, entregables y seguimiento a su cliente. | 11 |
| RF-009 | CUANDO se registre una solicitud de financiamiento, EL SISTEMA DEBERÁ crear un expediente con solicitante, monto, responsable, estado y documentación requerida. | 7 |
| RF-010 | CUANDO se asocie un inmueble y una tasación, EL SISTEMA DEBERÁ registrar identificación del bien, titulares, resultado, fecha y evidencia, manteniendo el historial. | 7 |
| RF-011 | CUANDO se intente aprobar o formalizar un expediente, EL SISTEMA DEBERÁ comprobar autoridad, condiciones, participantes, requisitos documentales y conformidades necesarias, mostrando faltantes si los hay. | 7 |
| RF-012 | CUANDO una operación se active mediante un desembolso, EL SISTEMA DEBERÁ exigir la formalización y registrar fecha, principal, participantes y evidencia. | 8 |
| RF-013 | CUANDO un préstamo formalizado quede desembolsado, EL SISTEMA DEBERÁ generar las obligaciones de intereses mensuales, derechos individuales y principal al vencimiento según sus condiciones vigentes. | 8 |
| RF-014 | CUANDO se confirme un pago del prestatario, EL SISTEMA DEBERÁ aplicar el importe a las obligaciones especificadas, actualizar saldos y registrar la evidencia sin duplicar registros en reintentos. | 9 |
| RF-015 | CUANDO se calcule una operación con comisión de colocación, EL SISTEMA DEBERÁ obtener el importe según la política aprobada y guardar el desglose correspondiente. | 6, 9 |
| RF-016 | CUANDO se registre la liquidación a un inversionista, EL SISTEMA DEBERÁ aplicar el importe a sus derechos de cobro, registrar evidencia y mostrar su saldo pendiente individual. | 9 |
| RF-017 | CUANDO un usuario intente consultar o modificar un recurso fuera de su alcance de empresa, área o relación, EL SISTEMA DEBERÁ denegar la operación en servidor y datos. | 1 |
| RF-018 | CUANDO se carguen datos manualmente, EL SISTEMA DEBERÁ validar campos, relaciones, duplicados y formato, informar errores comprensibles y conservar los cambios aceptados. | 2 |
| RF-019 | CUANDO se gestione una suscripción, mensaje o contacto, EL SISTEMA DEBERÁ permitir su registro manual. La integración automática con SaaS y WhatsApp se mantiene fuera del alcance aprobado actual. | Fuera de alcance |
| RF-020 | CUANDO se confirme un ingreso, gasto, transferencia o presupuesto de una empresa, EL SISTEMA DEBERÁ clasificarlo en su ámbito correcto y mantener saldos y reportes trazables. | 3 |
| RF-021 | CUANDO el operador ingrese un monto con un tarifario aplicable y completo, EL SISTEMA DEBERÁ aplicar las tasas, comisiones, gastos y plazos correspondientes y devolver las perspectivas de simulación. | 6 |
| RF-022 | CUANDO se asignen varios inversionistas a un préstamo, EL SISTEMA DEBERÁ validar que sus aportes concilien con el principal y calcular los derechos de cobro individualmente conforme a condiciones aprobadas. | 6, 8 |
| RF-023 | CUANDO se genere una propuesta a cada participante, EL SISTEMA DEBERÁ mostrar los importes y condiciones que correspondan a su rol y ámbito contractual autorizado. | 6, 12 |
| RF-024 | CUANDO se active una nueva versión de tarifario, EL SISTEMA DEBERÁ validar rangos y vigencia, usarla en futuras simulaciones aplicables y conservar las condiciones aprobadas de operaciones anteriores. | 6 |
| RF-025 | CUANDO se configure el caso de ejemplo de S/ 50 000 con tasa de prestatario 5 % e inversionista 4 %, EL SISTEMA DEBERÁ calcular S/ 2 500, S/ 2 000 y S/ 500 de intermediación mensual. | 6, 9 |
| RF-026 | CUANDO la comisión única configurada sea S/ 2 000 y el asesor tenga 50 % de participación, EL SISTEMA DEBERÁ mostrar S/ 1 000 para cada parte; si no existe asesor, corresponderá el total a la empresa. | 6, 9 |
| RF-027 | CUANDO un inmueble tenga dos titulares y falte la conformidad de uno, EL SISTEMA DEBERÁ impedir la formalización y mostrar el requisito pendiente. | 7 |
| RF-028 | CUANDO se registren cobros, liquidaciones y pagos de una operación, EL SISTEMA DEBERÁ conservar sus asignaciones independientes y conciliar el dinero gestionado, ingreso propio y fondos de terceros. | 3, 9 |
| RF-029 | CUANDO un participante abra una propuesta o documento, EL SISTEMA DEBERÁ entregar únicamente la versión autorizada para su cuenta y registrar acceso cuando corresponda. | 7, 12 |
| RF-030 | CUANDO Breicorp Capital registre el pago de S/ 2 000 al inversionista por cuenta propia ante un atraso del prestatario, EL SISTEMA DEBERÁ registrar el anticipo, mantener la deuda del prestatario y permitir su recuperación posterior sin duplicar liquidaciones. | 9 |
| RF-031 | CUANDO un propietario cree un área o asigne un nuevo rol, EL SISTEMA DEBERÁ aplicar la configuración y sus permisos sin cambiar el código de los módulos existentes. | 1 |
| RF-032 | CUANDO se registre evidencia de entrega o devolución de principal intermediado entre las partes, EL SISTEMA DEBERÁ actualizar su seguimiento contractual y distinguirlo de los movimientos propios de la empresa. | 8 |
| RF-033 | CUANDO una operación aplique una política configurada de mora, cancelación, pago parcial, anticipado o prórroga, EL SISTEMA DEBERÁ validar las condiciones autorizadas, registrar el cambio y preservar la historia de obligaciones ya confirmadas. | 6, 9 |
| RF-034 | CUANDO un asesor consulte el portal, EL SISTEMA DEBERÁ limitar sus prospectos, créditos y comisiones a los recursos que le correspondan por asignación. | 12 |
| RF-035 | CUANDO un solicitante o inversionista se registre públicamente, EL SISTEMA DEBERÁ crear una cuenta individual aislada de expedientes existentes hasta verificar identidad y relación. | 1, 12 |
| RF-036 | CUANDO el contador seleccione un RUC, EL SISTEMA DEBERÁ aplicar su régimen, periodos, cuentas y permisos sin mezclar datos de otro contribuyente. | 4, 5 |
| RF-037 | CUANDO se contabilice un hecho económico, EL SISTEMA DEBERÁ validar balance, periodo, cuentas y origen único. | 4 |
| RF-038 | CUANDO se ingrese un comprobante, EL SISTEMA DEBERÁ validar importes, tributos y vínculo contable, evitando duplicados. | 4 |
| RF-039 | CUANDO se solicite un libro, EL SISTEMA DEBERÁ generarlo desde asientos y registros válidos del RUC y periodo. | 4, 5 |
| RF-040 | CUANDO se genere un estado financiero, EL SISTEMA DEBERÁ reconciliar sus importes con saldos y asientos confirmados. | 4, 14 |
| RF-041 | CUANDO se prepare una obligación tributaria, EL SISTEMA DEBERÁ aplicar reglas de régimen y vigencia revisables e identificar configuraciones faltantes. | 5 |
| RF-042 | CUANDO se prepare un archivo fiscal, EL SISTEMA DEBERÁ usar el formato aprobado y marcar presentado solo con constancia válida. | 5 |
| RF-043 | Retirado del alcance. Clientes contables gestionados por personal interno, con aislamiento por RUC. | Fuera de alcance |
| RF-044 | CUANDO se registre un activo fijo con regla de depreciación aprobada, EL SISTEMA DEBERÁ calcular y generar el asiento revisable del periodo. | 4 |
| RF-045 | CUANDO exista incumplimiento del principal al vencimiento, EL SISTEMA DEBERÁ permitir registrar un adelanto conforme a la cobertura contractual y autorización correspondiente. | 9 |
| RF-046 | CUANDO un solicitante remita datos de su inmueble y préstamo, EL SISTEMA DEBERÁ registrar un expediente privado y remitirlo para revisión. | 12 |
| RF-047 | CUANDO se complete una verificación, EL SISTEMA DEBERÁ registrar su evidencia y habilitar solo las acciones de su nivel y relación aprobada. | 1, 12 |
| RF-048 | CUANDO una oportunidad esté aprobada y el módulo legalmente habilitado, EL SISTEMA DEBERÁ mostrar solo las fichas y datos autorizados a los participantes habilitados. | 13 |
| RF-049 | CUANDO un inversionista habilitado manifieste interés, EL SISTEMA DEBERÁ registrarlo independientemente de formalizar la inversión. | 13 |
| RF-050 | CUANDO un colaborador u operador se autentique, EL SISTEMA DEBERÁ permitir gestionar los recursos asignados según su permiso efectivo. | 7, 12 |


## 2. Criterios no funcionales propuestos

| ID | Criterio verificable |
| --- | --- |
| RNF-01 | Una sesión externa no obtiene registros de terceros mediante interfaz, rutas directas, consultas a API, exportaciones ni URL de archivo. Probar intentos cruzados entre dos cuentas de cada rol. |
| RNF-02 | Cada cambio sensible conserva actor, fecha, acción, recurso y resultado en auditoría segura; no aparecen valores de secretos en logs ni respuestas. |
| RNF-03 | Las operaciones monetarias se ejecutan con precisión exacta y consistencia transaccional. Probar concurrencia, redondeo, reintentos, reversos y conciliación. |
| RNF-04 | Las vistas principales funcionan a 375, 768, 1024 y 1440 px; campos etiquetados, foco visible, navegación por teclado, contraste y indicaciones de estado comprensibles. |
| RNF-05 | Pruebas iniciales con 10 000 personas, 100 000 registros y 50 sesiones; medir listados, filtros y operaciones. Se propone objetivo de respuesta p95 inferior a 2,5 s en consultas habituales del escenario representativo, sujeto a medición y revisión según infraestructura. |
| RNF-06 | Las obligaciones históricas y movimientos confirmados no se sobrescriben al modificar tarifas, permisos o políticas. Probar revisiones y recuperaciones con el historial original intacto. |
| RNF-07 | Se verifica restauración de base de datos y documentos en entorno de prueba. Objetivos iniciales de recuperación: RPO de 24 h y RTO de 8 h, sujetos al plan de respaldo aprobado. |
| RNF-08 | Crear una nueva área, rol, servicio o tarifario mediante configuración autorizada, y demostrar que entra en funcionamiento sin alterar el código del dominio existente. |
| RNF-09 | El sistema distingue mensajes de error validables por el usuario, incidentes operativos identificables en registros y fallos sensibles sin exponer información interna. |
| RNF-10 | Los entornos de desarrollo/prueba y producción tienen datos, credenciales y conexiones independientes. Probar que las credenciales de prueba no permiten operaciones de producción. |

## 3. Estrategia de pruebas y aceptación de negocio

1. Pruebas unitarias de simulaciones, tasas, tramos, porcentajes, redondeos, cronogramas, comisiones y anticipos. Los datos de los ejemplos serán fixtures de prueba, nunca tarifas predeterminadas de producción.
2. Pruebas de integración de PostgreSQL, transacciones, restricciones, políticas RLS, permisos, archivos y casos de reintentos concurrentes.
3. Pruebas end-to-end con perfiles representativos para los flujos de prospecto, suscripción, proyecto, contratación profesional y crédito hipotecario. Incluir cuentas externas de distintos clientes, inversionistas y asesores.
4. Pruebas de reportes con movimientos ficticios conciliados y fechas de corte, comprobando que los capitales intermediados, derechos de inversión, ingresos y anticipos no se contabilizan dos veces.
5. Revisión visual responsive, estados vacíos/carga/error, navegación por teclado y accesibilidad en los flujos críticos.
6. Prueba de rendimiento, recuperación, despliegue previo y piloto. El propietario validará los ejemplos y decisiones de negocio antes de utilizar datos reales.

## 4. Pre-mortem de The Architect (Gate B)

La revisión parte del escenario de un CRM técnicamente funcional que no se adopta, pierde confianza financiera o no puede ponerse en producción. Se examinaron los ocho ángulos de la herramienta.

| Ángulo | Evaluación |
| --- | --- |
| Supuestos | Los tipos de servicio y condiciones de financiamiento cambian. Las reglas configurables, versiones y casos aprobados deben impedir que una regla antigua se aplique a nuevas operaciones por accidente. |
| Mercado y adopción | Es una herramienta interna con usuarios reales identificados; el riesgo es que el equipo siga usando Excel y WhatsApp sin registrar los datos de forma consistente. La entrega gradual, formularios simples y responsables de datos reducen el riesgo. |
| Alternativas existentes | Distintos productos podrían cubrir CRM, proyectos o cobranza, pero la combinación de ambas empresas y las reglas hipotecarias justifican evaluar una solución integrada propia. Se propone arquitectura modular de complejidad controlada. |
| Viabilidad | Los módulos financieros requieren consistencia, permisos y documentos protegidos. El orden de sprints coloca los fundamentos y cálculos críticos antes del portal y reportes finales. |
| Economía y escala | El volumen de clientes aún no es conocido y el pago puntual a inversionistas crea exposición de caja. Medir capacidad y anticipos pendientes permite reaccionar al crecimiento. |
| Ejecución | El alcance es grande para el equipo actual. Cada sprint requiere criterios observables y pruebas aprobadas, con revisiones de avance y alcance. |
| Fracaso a seis meses | Un escenario probable sería la desconfianza en cifras por registros duplicados, movimientos sin evidencia o tarifas recalculadas retroactivamente. Las invariantes, conciliación y pruebas del ejemplo real son controles de diseño. |
| Punto ciego | Se gestionarán datos personales y contratos de dos empresas, con permisos externos y proveedores en la nube. Se deben revisar privacidad y documentación legal antes del despliegue, y auditar el aislamiento y la recuperación. |

### Registro de riesgos propuesto

| ID | Riesgo que se mantiene | Impacto | Mitigación y sprint |
| --- | --- | --- | --- |
| R-01 | Error de cálculo financiero, reparto o duplicación de una liquidación. | Alto | Versionado, exactitud decimal, idempotencia y pruebas de operaciones y anticipos. Sprints 3, 6, 8, 9. |
| R-02 | Acceso indebido a datos financieros y documentos de clientes, inversionistas o asesores. | Alto | Autorización por relación, RLS, MFA para perfiles privilegiados, archivos privados y pruebas cruzadas. Sprints 1, 7, 12, 15. |
| R-03 | Falta de liquidez para cubrir intereses adelantados por el incumplimiento de prestatarios. | Alto | Reportes de vencimientos, anticipos, saldos y exposición de caja; revisar las decisiones financieras con el propietario. Sprints 3, 9, 14. |
| R-04 | Pérdida de evidencia, imposibilidad de restaurar o incumplimiento de política de datos. | Alto | Respaldos independientes de datos y archivos, prueba de restauración e inventario de obligaciones de privacidad. Sprints 1, 12, 15. |
| R-05 | Incertidumbre de volumen y costos de nube al aumentar documentos y usuarios. | Medio | Objetivos de ensayo con datos ficticios, paginación e índices, observabilidad, evaluación del plan comercial y alertas de uso. Sprints 1, 14, 15. |
| R-06 | Los usuarios mantienen registros paralelos por ser difícil la carga y uso diario. | Alto | Flujos simples, capacitación y validación por las áreas en cada hito, datos manuales con controles de duplicidad. Sprints 2, 10, 11, 15. |
| R-07 | Alcance técnico excesivo o reglas configurables demasiado ambiguas para construir. | Alto | Resolver Gate A, limitar configuración a reglas estructuradas verificables, priorizar módulos y revisar dependencias por sprint. Sprint 0 y revisiones de cada sprint. |
| R-08 | Lanzar una red de financiamiento sin definir y validar su modalidad regulatoria. | Alto | Revisión legal, consulta a la SMV cuando corresponda y control de habilitación del catálogo. Sprints 0, 13 y 15. |

## 5. Decisiones aprobadas en Gate A

El propietario aprobó expresamente alcance, arquitectura, 15 sprints, registro OTP, verificación progresiva, roles y oportunidades. También autorizó la prueba aislada. La activación real queda sujeta a la validación regulatoria y los datos operativos se configurarán durante la implementación.
