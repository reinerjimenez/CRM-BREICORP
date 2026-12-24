# CRM Breicorp — Análisis de requerimientos

Estado: análisis en curso, previo al diseño y aprobación de arquitectura.

## Objetivos confirmados

- Centralizar y controlar la operación de Breicorp y Breicorp Capital.
- Facilitar el análisis gerencial e identificar oportunidades de mejora con reportes de las diferentes actividades.
- Proporcionar acceso al equipo interno de ambas empresas y exclusivamente a los clientes de Breicorp Capital (solicitantes de crédito e inversionistas) en el portal externo.
- Gestionar las operaciones de Breicorp Capital desde la evaluación inicial hasta el seguimiento, cobro y liquidación posterior al desembolso.

## Actores identificados

| Actor | Personas | Información confirmada |
| --- | ---: | --- |
| CEO y propietario | 1 perfil | Dirección del negocio; acceso completo a ambas empresas y aprobación individual |
| Administrador y propietario | 1 perfil | Administración del negocio; acceso completo a ambas empresas y aprobación individual |
| Marketing | 1 | Acceso limitado a su área |
| Desarrollo de plataformas digitales | 1 | Acceso limitado a su área |
| Contabilidad del SaaS de facturación | 2 | Acceso limitado a su área |
| Pasante de Administración freelance | 1 | Apoyo administrativo; alcance específico de permisos por definir |
| Solicitantes y prestatarios de Breicorp Capital | Por definir | Registro público, solicitudes hipotecarias, documentos, estado y consulta de sus contratos/pagos |
| Inversionistas | Por definir | Acceso externo para consultar sus servicios u operaciones, contratos, pagos, estados y documentos |
| Asesores de créditos hipotecarios | Por definir | Colaboradores con acceso restringido a prospectos, créditos y comisiones; modalidad y acciones por validar |

Se confirma acceso global y facultad de aprobación individual para los perfiles de CEO y administrador/propietario. Una sola persona ejerce ambos cargos en la actualidad; el sistema debe admitir responsables distintos en el futuro. El equipo cuenta con seis personas, incluida una pasante de Administración freelance. El personal tiene acceso conforme a su área. El modelo debe permitir ampliar departamentos, roles y asignaciones conforme crezca la organización. Los usuarios externos tendrán acceso a la información que corresponda a su servicio u operación y a sus condiciones contractuales. El propietario confirmó funciones de consulta; otras acciones en el portal siguen pendientes de definición.

## Herramientas utilizadas actualmente

| Herramienta | Confirmación | Decisión pendiente |
| --- | --- | --- |
| Excel | Se utiliza en la operación actual. | Los datos del CRM se cargarán manualmente conforme a su estructura. |
| WhatsApp | Se utiliza en la operación actual. | Registro manual de la información de las comunicaciones que corresponda al CRM. |
| SaaS de facturación de Breicorp | Se utiliza en la operación actual. | Registro manual en el CRM de la información comercial y operativa necesaria. |

El propietario descartó las integraciones automáticas en el alcance actual. La carga inicial y el mantenimiento de datos serán manuales, adaptándose al diseño del CRM. La modalidad específica de carga (formularios y, si se requiere, archivos preparados según un formato del CRM) está pendiente de precisar.

## Requisitos funcionales identificados

La lista recoge el alcance confirmado por el propietario y las funciones candidatas derivadas del portafolio público. Los detalles, prioridades y criterios de aceptación se validarán antes de la especificación final.

| ID | Funcionalidad | Estado |
| --- | --- | --- |
| RF-001 | Gestión de la operación interna de ambas empresas en una única solución. | Confirmado |
| RF-002 | Reportes para analizar y controlar las distintas operaciones empresariales. Indicadores confirmados en el apartado de reportes gerenciales. | Confirmado; definiciones, filtros y periodicidad por precisar |
| RF-003 | Portal de Breicorp Capital para que solicitantes, prestatarios e inversionistas consulten sus operaciones, contratos, pagos, estados y documentos. | Confirmado; los demás clientes de Breicorp no tendrán cuenta del CRM |
| RF-004 | Directorio de personas, empresas, contactos, prospectos y sus relaciones comerciales. | Candidato |
| RF-005 | Seguimiento de oportunidades comerciales, origen, responsable, actividades y estado. | Candidato |
| RF-006 | Seguimiento de contratos, planes, suscripciones, renovaciones, pagos, atención y soporte del SaaS. | Confirmado |
| RF-007 | Seguimiento de cotizaciones, presupuestos, tareas, entregables, avances y cobros de proyectos digitales. | Confirmado |
| RF-008 | Gestión de solicitudes, contratos, ejecución, responsables, documentación y seguimiento de servicios profesionales. | Confirmado |
| RF-009 | Gestión de solicitudes y expedientes de financiamiento. | Confirmado |
| RF-010 | Registro y seguimiento de inmuebles, evaluación y tasaciones. | Confirmado |
| RF-011 | Seguimiento de prestamistas, propuestas, contratos y formalización de garantías. | Contratos confirmados; reglas de formalización y vinculación por definir |
| RF-012 | Control de desembolsos de operaciones de financiamiento. | Confirmado |
| RF-013 | Gestión de cronogramas de pago durante la vigencia de las operaciones. | Confirmado |
| RF-014 | Gestión de cobranzas, seguimiento y registro de pagos. | Confirmado |
| RF-015 | Gestión de comisiones. | Confirmado; cálculo y momento de registro por definir |
| RF-016 | Gestión de liquidaciones a inversionistas y sus operaciones relacionadas. | Confirmado; Breicorp Capital cobra al prestatario y paga a los inversionistas sus intereses según las condiciones de inversión |
| RF-017 | Gestión de usuarios y permisos. Acceso completo para los perfiles de los propietarios, acceso limitado al área para el personal y acceso a información propia para clientes e inversionistas. | Confirmado; un usuario puede ejercer más de un perfil y cualquiera de los propietarios autorizados puede aprobar individualmente |
| RF-018 | Carga manual de datos conforme al esquema y validaciones del CRM. | Confirmado; modalidad de carga por precisar |
| RF-019 | Integración automática con el SaaS de facturación y WhatsApp. | Fuera del alcance actual, confirmado por el propietario |
| RF-020 | Gestión de ingresos, gastos, caja, cuentas bancarias y presupuestos de ambas empresas, por empresa y línea de negocio, para el control de tesorería y la rentabilidad. | Confirmado; flujos de registro, conciliación y aprobación por definir |
| RF-021 | Simulador de financiamiento que, a partir del monto solicitado, recupera tasas, comisiones, plazos, costos notariales y demás condiciones aplicables. | Confirmado; se alimenta del tarifario configurado por los propietarios |
| RF-022 | Soporte para uno o varios inversionistas participantes en un mismo préstamo, con registro individual de aportes y pagos. | Confirmado; reglas de distribución por definir |
| RF-023 | Resultados del simulador diferenciados para solicitante, prestatario y Breicorp Capital, con información de la participación de los inversionistas. | Confirmado para las tres primeras perspectivas; detalle de la vista del inversionista por definir |
| RF-024 | Administración de tarifarios de créditos hipotecarios desde el CRM, con rangos de monto, intereses, plazos, comisiones, gastos y vigencia. Inicio sin tarifas predeterminadas. | Confirmado; historial de condiciones y modificación por propietarios como requisitos derivados |
| RF-025 | Registro del componente de ingresos mensuales de Breicorp Capital por cada crédito. Distribución del interés total del prestatario entre inversionistas y empresa. | Confirmado; en el ejemplo, Breicorp Capital cobra el 5 %, paga el 4 % al inversionista y conserva el 1 % sobre el principal |
| RF-026 | Registro y parametrización de la remuneración del asesor del crédito hipotecario, con posibilidad de asociar un asesor a cada operación. | Confirmado; en el ejemplo el asesor recibe el 50 % de la comisión de colocación en pago único. Sin asesor, la comisión íntegra corresponde a Breicorp Capital |
| RF-027 | Registro de los titulares del inmueble y control de sus conformidades para hipotecarlo. | Confirmado para inmuebles de dos propietarios; ambos deben consentir. Evidencia y reglas de avance por definir |
| RF-028 | Registrar por separado cobros del prestatario, obligaciones y pagos realizados a cada inversionista, ingresos propios y conciliación de los fondos administrados. | Confirmado; los atrasos requieren control de anticipos propios de Breicorp Capital |
| RF-029 | Generar y consultar propuestas y documentos apropiados a cada participante. El portal del inversionista muestra su aporte, tasa y derechos de cobro acordados, sin exponer el margen interno de la intermediación ni los datos contractuales ajenos fuera de su autorización. | Confirmado; detalle de documentos y vistas por validar |
| RF-030 | Control de pagos a inversionistas con recursos propios de Breicorp Capital cuando el prestatario incumple el vencimiento mensual, incluyendo anticipos pendientes de recuperación y movimientos de caja. | Confirmado; forma de recuperar anticipos por definir |
| RF-031 | Configuración de áreas, puestos, usuarios y permisos conforme al crecimiento de las dos empresas, admitiendo múltiples responsabilidades por usuario. | Confirmado por la estructura actual y previsión de crecimiento |
| RF-032 | Seguimiento documental del desembolso y devolución de principal entre las partes sin registrarlo como ingreso ni egreso propio de la intermediaria. | Interpretación de la aclaración del propietario sobre su rol de intermediario; por confirmar en la aprobación del diseño |
| RF-033 | Configuración de políticas de mora y penalidades, pagos parciales, cancelaciones anticipadas y ampliaciones de plazo, con condiciones aplicables a cada operación. | Confirmado; valores parametrizados por el administrador |
| RF-034 | Acceso de colaboradores asesores internos y externos a prospectos, créditos y comisiones asignados. | Confirmado; permisos concretos de creación y gestión propuestos en el diseño |
| RF-035 | Registro público de cuentas de solicitantes e inversionistas de Breicorp Capital, verificación práctica de contacto e identidad y vinculación autorizada a los recursos correspondientes. | Confirmado el registro público; mecanismo por validar |
| RF-036 | Contabilidad general y tributaria integral de ambas empresas y clientes de servicios contables, con configuración por RUC y régimen fiscal. | Confirmado; las empresas tienen distintos regímenes y se configurará cada uno por contribuyente |
| RF-037 | Plan contable, periodos, asientos de partida doble, comprobantes, provisiones, ajustes, reversos y cierres. | Propuesta necesaria para la nueva función contable |
| RF-038 | Registro y conciliación contable de compras, ventas, cobros, pagos y documentos tributarios, con trazabilidad al origen operativo. | Confirmado el origen de emisión en el SaaS existente, manteniendo carga y conciliación en el CRM |
| RF-039 | Libro diario, mayor, caja y bancos, inventarios y balances y registros electrónicos aplicables según las obligaciones configuradas. | Propuesto; aplicabilidad por RUC y periodo por definir |
| RF-040 | Balance de comprobación y estados financieros contables por empresa y periodo. | Propuesto como parte de contabilidad integral |
| RF-041 | Determinación y papeles de trabajo de obligaciones tributarias, con parámetros actualizables y revisiones del contador. | Propuesto; alcance fiscal y regímenes por precisar |
| RF-042 | Preparación y revisión de libros, declaraciones de referencia y archivos relacionados con SUNAT, SIRE y PLE cuando correspondan, junto a control de declaraciones y vencimientos para presentación manual por el contador. | Confirmado; la conexión y presentación automática a SUNAT quedan fuera del alcance actual |
| RF-043 | Portal externo de clientes contables para cargar documentos y consultar informes. | Retirado del alcance por la última instrucción; el personal interno seguirá gestionando y registrando la contabilidad por RUC |
| RF-044 | Gestión contable de activos fijos, depreciaciones, provisiones y registro de hechos económicos de planillas e inventarios. | Confirmado; cálculo integral de planillas y control operativo de stock quedan fuera del alcance inicial |
| RF-045 | Configurar por contrato de financiamiento la cobertura de principal frente al incumplimiento final, y registrar los adelantos de principal a cargo de Breicorp Capital cuando estén acordados. | Confirmado; la cobertura depende de cada contrato |
| RF-046 | Autoservicio de solicitantes para registrar datos del inmueble, solicitud de préstamo, fotos y documentos privados, remitir el expediente y seguir su revisión. | Candidato derivado de la nueva idea de portal hipotecario |
| RF-047 | Perfil y verificación progresiva de solicitantes e inversionistas, con revisión administrativa y corrección de observaciones. | Confirmado el objetivo de verificación práctica; flujo propuesto |
| RF-048 | Catálogo de oportunidades hipotecarias con evaluación y aprobación de Breicorp Capital obligatorias antes de difundir una ficha a inversionistas habilitados. | Confirmado el control de publicación; activación real sujeta a validación regulatoria |
| RF-049 | Control de manifestaciones de interés, evaluación, asignación y formalización de participantes. | Mecanismo recomendado para el catálogo; por aprobar globalmente y sujeto a condiciones de habilitación |
| RF-050 | Panel y permisos de operaciones y colaboradores internos/externos de Breicorp Capital para gestionar verificación, solicitudes, evaluación, propuestas y seguimiento. | Confirmados los perfiles de asesores y la aprobación previa de oportunidades; diseño de permisos propuesto |

## Modelo de negocio de Breicorp Capital

- Los inversionistas aportan los fondos del préstamo.
- Un préstamo puede tener uno o varios inversionistas. Hasta el momento solo se ha presentado el caso de un inversionista por préstamo.
- En la última aclaración, el propietario indicó que Breicorp Capital se encarga de cobrar al prestatario, tramitar los documentos y pagar puntualmente a los inversionistas. Este flujo reemplaza la respuesta previa que indicaba pago directo al inversionista.
- Si el prestatario se retrasa con el interés mensual, Breicorp Capital paga al inversionista puntualmente con recursos propios. Los anticipos y recuperaciones deberán quedar identificados por operación y obligación.
- Breicorp Capital actúa como intermediario legal entre las partes respecto al principal. Se interpreta que el principal circula ordinariamente entre inversionista y prestatario, con registro de desembolso y devolución como evidencia. El propietario precisó que una eventual cobertura del principal ante incumplimiento al vencimiento dependerá del contrato de cada operación; si corresponde, se registrará como adelanto de recursos propios separado del interés.
- Breicorp Capital obtiene ingresos mediante una comisión por la colocación del préstamo.
- Según el propietario, los prestatarios pagan intereses mensualmente y devuelven el capital al vencimiento. En el ejemplo confirmado, Breicorp Capital recibe un punto porcentual mensual sobre el principal y el inversionista cuatro puntos; ambos componentes forman la tasa total del 5 %.
- La comisión de colocación del 4 % en el ejemplo se distribuye por mitades entre el asesor y Breicorp Capital. La remuneración del asesor es única. Las condiciones se configurarán desde el CRM, sin valores predeterminados.
- Sin asesor, Breicorp Capital recibe la totalidad de la comisión. El inversionista consulta las condiciones de su propia inversión, incluyendo la tasa de interés del inversionista establecida para su operación; el margen de intermediación corresponde a la gestión interna autorizada.
- En inmuebles de dos propietarios, ambos deben dar su conformidad para la hipoteca.
- El capital aportado, los movimientos del préstamo y la comisión de Breicorp Capital deben identificarse por separado para que los reportes propios de la empresa y los reportes de inversión sean coherentes.
- Se requiere cálculo automático de las condiciones financieras a partir del monto. Véase [03-reglas-financiamiento.md](03-reglas-financiamiento.md) para las reglas publicadas y pendientes.
- Los mecanismos propuestos para registro del desembolso, distribución individual, calendario, cobro, comisión y liquidación están detallados en la especificación de financiamiento y se someterán a confirmación final del diseño.

## Reportes gerenciales confirmados

| Grupo | Indicadores solicitados | Definición pendiente |
| --- | --- | --- |
| Finanzas corporativas | Ingresos, gastos y rentabilidad por empresa. | Fuente de los movimientos, periodos y criterio de cálculo. |
| Clientes y comercial | Clientes activos y nuevas contrataciones. | Definición de cliente activo, fecha de conversión y segmentación. |
| Cobranzas | Morosidad y cuentas pendientes. | Reglas de vencimiento, saldo y antigüedad. |
| Marketing | Rendimiento de campañas comerciales. | Origen de prospectos, costos, conversiones y atribución. |
| Breicorp Capital | Capital colocado, comisiones e inversiones. | Diferenciación entre fondos de inversionistas e ingresos de la intermediación. |
| Desarrollo | Avance de proyectos digitales. | Hitos, entregables, estados y método de cálculo del avance. |
| Productividad | Productividad por área y trabajador. | Métricas comparables según las responsabilidades de cada área. |

## Requisitos no funcionales iniciales

- Protección de datos personales, financieros y documentos vinculados con las operaciones.
- Control de acceso a la información mediante identidad y permisos verificados en el servidor, incluyendo aislamiento entre usuarios externos.
- Trazabilidad de cambios, aprobaciones y operaciones que afecten al saldo, condiciones o estado de un expediente.
- Integridad y conciliación de cálculos y movimientos monetarios, usando las condiciones acordadas en cada operación.
- Mantenibilidad, respaldo, recuperación y posibilidad de incorporar nuevas líneas de negocio conforme a la evolución de la empresa.

Estos requisitos se deben traducir en reglas verificables según la operación real y la arquitectura finalmente aprobada.

## Entrevista de análisis funcional — ronda 1 (respuestas)

1. Actualmente se utiliza Excel, WhatsApp y el SaaS de facturación de Breicorp. La forma de migración e integración de datos se definirá después.
2. El CEO y el administrador, ambos propietarios, tendrán acceso completo a las dos empresas. Los demás trabajadores tendrán acceso según su área.
3. Los clientes e inversionistas podrán consultar sus servicios, contratos, pagos, estados y documentos.

## Entrevista de análisis funcional — ronda 2 (respuestas)

1. Los datos se cargarán manualmente, adaptándose al CRM; se descartan integraciones automáticas en el alcance actual.
2. Los inversionistas aportan el capital y Breicorp Capital cobra una comisión por colocar el préstamo. El flujo detallado de pagos y liquidaciones aún debe precisarse.
3. Se requiere la totalidad de los indicadores propuestos: ingresos, gastos y rentabilidad; clientes y contrataciones; morosidad y pendientes; campañas; capital colocado, comisiones e inversiones; avance de proyectos y productividad.

## Entrevista de análisis funcional — ronda 3 (respuestas)

1. Inicialmente se indicó que los prestatarios pagan directamente a los inversionistas. En la ronda 6 se corrigió el flujo: Breicorp Capital se encarga de la cobranza y del pago al inversionista. Puede participar más de un inversionista en un préstamo, aunque aún no se ha presentado ese caso en la práctica.
2. El CRM debe conocer las tasas, comisión de colocación, gastos notariales, plazos y demás condiciones por tramo de monto, para que una consulta de financiamiento produzca los resultados correspondientes al solicitante, prestatario y empresa con solo ingresar el monto.
3. Sí, se requiere gestionar todos los procesos propuestos de SaaS, desarrollo de plataformas digitales y servicios profesionales.

## Entrevista de análisis funcional — ronda 4 (respuestas)

1. El propietario proporcionó el folleto de créditos hipotecarios actualizado. Indicó expresamente que configurará el tarifario desde el propio CRM y que las condiciones no deben venir predeterminadas. El tarifario de la web pública está desactualizado.
2. Se pagan intereses cada mes y se devuelve el capital al vencimiento. Breicorp Capital cobra el 1 % del interés mensual, según el propietario. El asesor recibe una remuneración adicional cuya regla aún no se conoce. El documento actualizado también publica una comisión única de colocación del 4 %, pendiente de validar cómo convive con el cobro mensual.
3. Se confirma la necesidad de gestionar ingresos, gastos, caja, cuentas bancarias y presupuestos de ambas empresas.

## Entrevista de análisis funcional — ronda 5 (respuestas)

1. Para S/ 50 000, el interés total mensual de S/ 2 500 se divide en S/ 2 000 para el inversionista y S/ 500 para Breicorp Capital. La comisión única del 4 % es S/ 2 000. El propietario indicó gastos notariales de S/ 750 en este ejemplo, documentado en la especificación de financiamiento.
2. El asesor recibe S/ 1 000 (50 % de la comisión única), y Breicorp Capital recibe los S/ 1 000 restantes. Ese es el único ingreso del asesor en la operación de ejemplo.
3. El propietario precisó que, si el inmueble pertenece a dos personas, ambas deben estar de acuerdo con la hipoteca. Las políticas de aprobación interna por el CEO y el administrador aún están pendientes.

## Entrevista de análisis funcional — ronda 6 (respuestas)

1. Breicorp Capital realiza la cobranza y la gestión documental y paga puntualmente a los inversionistas. El inversionista conoce la tasa de su inversión, por ejemplo 4 %, y el prestatario tiene la tasa total del crédito, por ejemplo 5 %. Queda por precisar el momento de cobro de la comisión única y los gastos notariales.
2. Si una operación se coloca sin asesor, Breicorp Capital recibe el total de la comisión de colocación.
3. Cualquiera de los propietarios autorizados puede aprobar individualmente. En la actualidad, el CEO y el administrador son una misma persona, el propietario de la empresa.

## Entrevista de análisis funcional — ronda 7 (respuestas)

1. Sí. Breicorp Capital utiliza recursos propios para pagar puntualmente al inversionista cuando el prestatario se retrasa.
2. Breicorp Capital solo actúa como intermediario legal entre ambas partes respecto al principal. La interpretación operativa es desembolso y devolución directamente entre las partes, con registro documental en el CRM. El momento de cobro de comisión y gastos notariales sigue pendiente.
3. La sexta persona es una pasante de Administración freelance. La empresa está creciendo y se podrán habilitar más áreas en el futuro.

## Entrevista de análisis funcional — ronda 8 (respuestas)

1. El propietario desea que las reglas de mora, penalidades, pagos parciales, anticipados y ampliaciones de plazo se configuren desde el propio CRM.
2. Los asesores tendrán cuentas de acceso y solo podrán consultar sus prospectos, créditos y comisiones. Se debe validar si también pueden crear prospectos propios o si únicamente consultan registros asignados.
3. Supabase será la plataforma de datos. El alojamiento web será Vercel o Cloudflare, utilizando All Deploy durante la fase de despliegue.

## Entrevista — transición a arquitectura (respuestas)

1. Se confirma Vercel como alojamiento del CRM y Supabase como plataforma de datos.
2. El propietario no dispone actualmente de una cifra exacta de clientes; el CRM debe diseñarse y verificarse para poder crecer.
3. El diseño deberá ser moderno, profesional, minimalista, corporativo y adaptable a todos los dispositivos. Véase [05-diseno-visual.md](05-diseno-visual.md).

Durante el desarrollo se utilizarán ECC, Superpowers y Agent Skills, junto con las herramientas locales de frontend. Spec Kit y Context7 se considerarán opcionales. Las responsabilidades y fases de uso se recogen en [06-herramientas-desarrollo.md](06-herramientas-desarrollo.md).

Se desarrolla la propuesta técnica en [04-propuesta-arquitectura.md](04-propuesta-arquitectura.md). La arquitectura y las decisiones de alcance serán aprobadas antes de generar el blueprint definitivo de The Architect.

El calendario operativo por sprints está en [tasks/plan.md](../tasks/plan.md) y el backlog preliminar en [tasks/todo.md](../tasks/todo.md).

### Ampliación durante el cierre del Sprint 0

El propietario confirmó el registro público de cuentas externas y solicitó contabilidad tributaria y fiscal completa. Se llevarán tanto los dos RUC propios como los de clientes de servicios contables. Los regímenes fiscales difieren entre contribuyentes y se configurarán por RUC y vigencia. El CRM preparará libros, declaraciones de referencia y archivos compatibles para revisión/presentación manual; la emisión de comprobantes continuará en el SaaS. Inicialmente se contempló un portal contable, pero la última instrucción lo retiró: los trabajadores del CRM registrarán comprobantes y emitirán reportes de los clientes contables desde el área interna. Se gestionarán activos fijos y contabilizarán hechos de planillas e inventarios, con sus registros y obligaciones; los módulos operativos completos de remuneraciones y stock se difieren. El módulo contable tendrá aislamiento adicional por contribuyente. Véase [10-contabilidad-tributaria.md](10-contabilidad-tributaria.md).

## Revisión del alcance del portal hipotecario

Los únicos clientes externos con cuenta serán solicitantes, prestatarios e inversionistas de Breicorp Capital. El resto de clientes se gestiona internamente; sus sistemas actuales continúan siendo su canal. El propietario propuso explorar una red de oportunidades con inmuebles y solicitudes de crédito. Se recomienda validar el portal y separar la activación de publicación y participación conforme al marco aplicable. Los perfiles, flujos y cuestiones abiertas se documentan en [11-portal-hipotecario.md](11-portal-hipotecario.md).

## Decisiones posteriores de análisis

Quedan pendientes los procesos y reglas de negocio de cada línea, las definiciones y filtros de indicadores, responsables de aprobación, permisos por acción, forma de registro de movimientos monetarios, gestión de documentos, prioridades de la primera versión, restricciones tecnológicas y operativas, volumen, riesgos y requisitos de seguridad y continuidad.

## Decisiones confirmadas en la entrevista sobre el catálogo

El propietario indicó que se está evaluando legalmente el modelo de plataforma y espera una validación favorable; aún no se presume concluida. Habrá asesores internos y externos. Breicorp Capital evaluará y aprobará cada oportunidad antes de publicarla. Se propone incorporar la red de oportunidades como un sprint específico, deshabilitada para operaciones reales hasta que se verifiquen las condiciones aplicables. Véase [11-portal-hipotecario.md](11-portal-hipotecario.md).
