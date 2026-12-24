# CRM Breicorp — Especificación funcional para aprobación

Estado: propuesta de cierre del Sprint 0. Los flujos y criterios siguientes consolidan las respuestas del propietario. Las decisiones pendientes están identificadas en el apartado final y deberán cerrarse antes de incorporar la especificación al blueprint de The Architect.

## 1. Alcance común

El sistema será una aplicación web corporativa para Breicorp y Breicorp Capital. Tendrá usuarios internos, solicitantes/prestatarios e inversionistas de Breicorp Capital y colaboradores autorizados; los demás clientes se gestionarán internamente. Las personas y empresas se identificarán en un directorio común y cada relación comercial, contrato, operación, documento o movimiento tendrá un ámbito de acceso definido.

Se gestionarán manualmente los datos, cobros, pagos, evidencia y condiciones comerciales. Según las respuestas registradas, el CRM calculará y generará cronogramas y propuestas de manera automática a partir de reglas administradas por los propietarios. Se propone que el sistema programe y registre obligaciones y alertas, y que las transferencias de fondos las ejecuten personas autorizadas fuera del CRM. No habrá conexión automática con el SaaS, WhatsApp ni bancos en la primera versión.

## 2. Administración organizacional

El propietario podrá gestionar las dos empresas, departamentos, cargos, usuarios, roles y permisos. Cada usuario tendrá una cuenta personal; la misma cuenta podrá ejercer varias funciones. Actualmente hay una persona con los cargos de CEO y administrador, una persona de marketing, una de desarrollo, dos de contabilidad del SaaS y una pasante de Administración freelance.

Flujo propuesto: crear usuario, asociar su identidad a la persona correspondiente, asignar áreas y roles, emitir invitación, activar cuenta, modificar permisos o suspender cuenta. La suspensión interrumpe el acceso, conservando historial y referencias a las operaciones existentes.

El propietario podrá aprobar créditos, tarifas, ajustes financieros y movimientos sensibles de forma individual. Si existe más de un propietario autorizado en el futuro, cualquiera de ellos podrá realizar la aprobación. La condición de aprobación de los propietarios del inmueble es independiente de la aprobación interna de Breicorp Capital.

## 3. Directorio, gestión comercial y marketing

### Datos relevantes

- Persona natural o jurídica, documento de identificación, nombres o razón social, canales de contacto, domicilio comercial cuando corresponda y relaciones con cada empresa.
- Prospecto: origen, fecha, campaña, empresa o línea de negocio de interés, responsable asignado, datos básicos, necesidad, situación y última actividad.
- Oportunidad: servicio, importe estimado y moneda si se dispone, etapa, responsable, próxima acción, resultado y motivo de pérdida o cancelación.
- Actividades: llamada, mensaje, reunión, demostración, tarea, nota, documento o seguimiento; fecha, responsable, vencimiento y resultado.
- Campaña: nombre, canal, periodo, costo y oportunidades asociadas.

### Flujo propuesto

1. Buscar antes de crear una persona o empresa. Si ya existe, asociar la relación comercial correspondiente; gestionar coincidencias ambiguas mediante revisión autorizada.
2. Registrar prospecto y asignarlo al área o trabajador autorizado.
3. Calificar su necesidad, registrar interacciones, programar seguimiento y abrir oportunidad.
4. Preparar cotización o propuesta y consignar su estado.
5. Cerrar oportunidad como ganada, perdida o cancelada. Una oportunidad ganada puede generar un contrato, suscripción, proyecto, servicio profesional o expediente de financiamiento. Conservar la relación con el prospecto y la campaña originales.

### Estados sugeridos

 prospecto nuevo → contactado → calificado → propuesta → ganado / perdido / cancelado.

Una oportunidad puede retomar el seguimiento con registro del motivo. Al formalizarse, el estado contractual y el estado comercial se almacenarán por separado, de forma que un servicio posterior o su vencimiento no altere la historia comercial.

## 4. SaaS de facturación de Breicorp

- Catálogo administrable de planes y servicios comerciales: nombre, vigencia, precio, moneda, periodicidad, características y estado. Se registrarán los valores vigentes sin copiar automáticamente tarifas del sitio público.
- Suscripción: cliente, plan, condiciones acordadas, fechas de inicio y vencimiento, periodicidad, importe, responsable, contrato y estado.
- Renovación: registrar nueva vigencia y obligación de pago según las condiciones aceptadas; conservar los periodos anteriores.
- Cobranza: generar el pendiente correspondiente y asociar los pagos registrados con su obligación; consultar saldo, vencimientos, historial y evidencia.
- Soporte: solicitud o incidencia, canal, prioridad, responsable, categoría, estado, seguimiento y resolución.

Estados propuestos de suscripción: borrador, pendiente de activación, activa, suspendida, vencida, cancelada. Los cambios del estado estarán sujetos al servicio contratado y a la aprobación o permiso correspondiente. La renovación o suspensión del CRM es un estado administrativo; el usuario definió que no se conectará con el SaaS para modificar sus servicios automáticamente.

## 5. Desarrollo de plataformas digitales

Un proyecto digital se asocia a un cliente, oportunidad, cotización y contrato. Contiene descripción del alcance, responsable, fechas, presupuesto y entregables. Cada tarea tiene un responsable, estado, prioridad y vencimiento; cada hito tiene un resultado esperado, evidencia y aprobación cuando aplique.

Flujo: cotización → aprobación comercial → contrato → proyecto activo → tareas e hitos → entregas → aceptación y cierre. Los cambios de alcance y precio se registran como revisiones aprobadas. Se gestionan cobros según adelantos, hitos o fechas negociadas, vinculados a las obligaciones de la empresa correspondiente.

Estados del proyecto: propuesta, planificado, en ejecución, en pausa, finalizado, cancelado. Estados de tarea: pendiente, en curso, en revisión y completada. El avance se calculará por hitos completados con pesos configurados, o por tareas completadas si no existen hitos ponderados. El responsable podrá ver el origen del cálculo.

## 6. Servicios profesionales

Se dispondrá de un catálogo administrable de servicios de contabilidad, finanzas, consultoría, orientación legal, formalización y otros servicios aceptados por la empresa. Cada solicitud podrá tener diagnóstico, propuesta, contrato, responsable, fechas, entregables, documentos y obligaciones de cobro.

Flujo: solicitud → revisión inicial → propuesta → contratación → ejecución → entrega → seguimiento o cierre. El calendario y forma de cobro (único, recurrente o por hitos) se definirá en cada contrato. Los responsables registrarán avances y evidencia de entregables conforme al área autorizada.

## 7. Breicorp Capital — flujo hipotecario

### 7.1 Simulación y evaluación

1. Registrar o localizar al prospecto solicitante.
2. Introducir el importe solicitado. El simulador busca un único tarifario activo que cubra el monto y calcula condiciones para el solicitante, inversionista y Breicorp Capital.
3. Verificar la viabilidad de la solicitud. Registrar uso previsto del financiamiento, información de evaluación, inmueble, documentación y responsables.
4. Registrar propietarios y garantías; cada titular deberá tener evidencia de conformidad antes de formalizar. Se propone requerir a todos los titulares cuando existan varios.
5. Registrar tasaciones y resultado de la revisión documental. Las reglas de elegibilidad, lista de documentos y límites de valor serán administrables o se verifican como lista de control, según los criterios seleccionados por el propietario.
6. Asociar uno o varios inversionistas y asesor, cuando corresponda. Registrar aportes y condiciones individuales, con suma de principal coherente con el importe a financiar.
7. Presentar las propuestas a los participantes según su rol. Guardar una revisión de las condiciones calculadas; una nueva modificación de tarifas afectará propuestas nuevas.

### 7.2 Formalización y desembolso

Flujo de estados propuesto: consulta, evaluación, tasación y revisión documental, propuesta, pendiente de aprobación, aprobado, en formalización, formalizado, desembolsado y vigente; estados terminales: rechazado, cancelado o cerrado. La morosidad será una condición derivada de sus obligaciones y no sustituirá el estado contractual.

La aprobación requiere un propietario autorizado de Breicorp Capital. La formalización requiere completar la lista de documentos y registrar las conformidades de titulares. Guardar los contratos firmados y la garantía, con fechas y evidencias. El desembolso tendrá importe, fecha, referencia, participantes y evidencia. El flujo ordinario del principal se registra entre prestatario e inversionista como evento documental. La cobertura del principal ante incumplimiento final se configura por contrato, y cualquier importe adelantado por Breicorp Capital se registra como movimiento de fondos propios y cuenta pendiente de recuperación según acuerdo aprobado.

### 7.3 Gestión durante la vigencia

Una operación aprobada y desembolsada conserva una instantánea de condiciones: principal, fecha de inicio, vencimiento, tasas del prestatario, aportes y tasas de inversionistas, comisión, gastos, asesor, políticas de mora y reglas de modificaciones. Genera obligaciones mensuales de intereses y obligación final por principal. El calendario de cada inversionista se basa en sus condiciones. Guardar los cobros, liquidaciones, anticipos y recuperaciones, cada uno con evidencias y estados independientes.

Cuando el prestatario se retrasa, Breicorp Capital paga puntualmente los intereses del inversionista con fondos propios. Registrar el adelanto por operación y periodo. Cuando el prestatario paga posteriormente, registrar la recuperación y el saldo del anticipo; evitar duplicar el interés pagado al inversionista. Gestionar cobros parciales, mora, pago anticipado, prórroga y ajustes mediante las reglas aprobadas que se configuren dentro del CRM.

### 7.4 Cierre de operación

Registrar evidencia de devolución del principal al inversionista, cumplimiento de intereses y liquidaciones, estado de las comisiones y gastos, obligaciones pendientes y documentación de cancelación de garantía cuando corresponda. El cierre requiere que los responsables revisen los saldos o dejen constancia de la resolución aprobada de obligaciones pendientes. Una operación cerrada mantiene toda su evidencia y condiciones históricas.

### 7.5 Asesores

El asesor se vincula a los prospectos y créditos que le correspondan. Su remuneración se calcula según la política de comisión vigente y aprobada para esa operación. En el ejemplo confirmado, participa con el 50 % de la comisión única de colocación y sin asesor el total pertenece a la empresa. El asesor puede consultar sus prospectos, créditos y comisiones. Se debe definir si el registro inicial de prospectos puede ser una acción asignada mediante permiso.

## 8. Administración financiera

El propietario confirmó ingresos, gastos, caja, cuentas bancarias y presupuestos para ambas empresas. Se propone gestión administrativa integrada que registre manualmente obligaciones y transferencias ejecutadas fuera del CRM.

- Cuenta financiera: empresa propietaria, tipo (caja o bancaria), moneda, identificación administrativa, estado y saldo calculado de sus movimientos confirmados. Registrar saldo inicial con fecha y aprobación.
- Obligación: empresa, tercero, servicio u operación origen, concepto, importe, moneda, vencimiento y saldo pendiente. Distinguir cuenta por cobrar, cuenta por pagar y fondos de terceros.
- Movimiento: fecha, cuenta de origen/destino, empresa, concepto, importe, referencia, evidencia y responsable. Una transferencia entre cuentas internas registra ambos extremos y no se considera ingreso o gasto externo. Mantener la empresa propietaria de cada cuenta.
- Pago: se aplica a una o varias obligaciones por asignaciones trazables, admitiendo pagos parciales según su regla. Una corrección de movimiento confirmado se realiza mediante reverso relacionado y nuevo registro cuando corresponda.
- Presupuesto: empresa, área, categoría, periodo, importe planificado y ejecución. Registrar revisiones aprobadas de presupuesto.
- Conciliación: confrontar registros del CRM con extractos o comprobantes aportados manualmente, identificar diferencias y dejar evidencia de revisión.

Los fondos que corresponden a inversionistas y la recuperación de anticipos se distinguirán de ingresos propios. Se mostrarán por separado importes cobrados/pagados efectivos y obligaciones devengadas de gestión. El propietario confirmó que el CRM incluirá contabilidad general y tributaria completa para ambas empresas y clientes del servicio contable, con sus registros por contribuyente, preparación de libros y declaraciones y presentación manual por el contador. La emisión de comprobantes permanecerá en el SaaS existente. Los mecanismos contables específicos se describen en [10-contabilidad-tributaria.md](10-contabilidad-tributaria.md).

## 9. Portales y documentación

El propietario confirmó que se permitirá el registro público de cuentas, además de la posibilidad de invitación administrada. La cuenta creada se verificará mediante correo y se asociará a una identidad y relación validada antes de conceder acceso a información existente. El registro público no otorga automáticamente permisos privilegiados, asignación como asesor ni acceso a expedientes de terceros. Cada cuenta ve información acorde con su relación y permiso. El propietario puede gestionar altas, cambios y suspensión. Los perfiles externos pueden consultar y descargar documentos propios habilitados; las acciones de registro de prospectos u otros cambios quedan condicionadas a permisos aprobados.

- Solicitante de Capital: registro público, perfil, presentación y seguimiento de solicitud hipotecaria, inmueble, documentación privada, propuestas y observaciones.
- Prestatario: solicitudes y contratos propios, condiciones de su crédito, obligaciones, pagos, estado del expediente, cronograma y documentos autorizados.
- Inversionista: participaciones, condiciones de su inversión, contratos autorizados, cronograma de sus derechos de cobro, liquidaciones y evidencia de pago que le corresponde.
- Asesor: prospectos asignados, operaciones vinculadas, estado y comisiones propias.
- Los clientes de Breicorp, incluidos clientes de servicios contables, se gestionan exclusivamente en el CRM interno. El personal registra sus documentos y emite sus informes; no tendrán cuenta externa del CRM.

Se propone generar propuestas, cronogramas y reportes PDF desde plantillas controladas y versionadas. Los contratos firmados, tasaciones, documentos de identidad, garantías y evidencias podrán adjuntarse mediante archivos privados. Se guarda versión, origen, registro asociado, clasificación, acceso permitido, carga y revisión. Las formalizaciones y firmas son realizadas por las partes conforme al procedimiento aprobado y registradas en el CRM con su evidencia.

La idea de la red de oportunidades hipotecarias, el alta y la verificación de usuarios y los roles de asesores y operaciones se desarrollan en [11-portal-hipotecario.md](11-portal-hipotecario.md). Su alcance y condiciones de lanzamiento se validarán antes del blueprint definitivo.

## 10. Alertas y reportes

Se proponen alertas dentro del CRM por actividad vencida, renovación, entrega, pago de prestatario, obligación de liquidación a inversionista, anticipo pendiente y revisión de expediente. Las alertas serán consultables por fecha, estado y responsable, con configuración de anticipación por tipo. El estado de la obligación se calcula por saldo y vencimiento.

Los indicadores deben ser auditables desde sus listados, con fecha de corte y filtros por empresa, área, línea, cliente y periodo según corresponda. Las cifras de distintas monedas no se agregarán sin una política de conversión previamente definida. Se propone moneda PEN como base y catálogo opcional de monedas si se requiere.

| Indicador | Definición propuesta |
| --- | --- |
| Ingresos cobrados | Suma de entradas propias confirmadas del periodo, excluyendo fondos de terceros, transferencias y recuperación del principal de anticipos. |
| Gastos pagados | Suma de salidas propias confirmadas clasificadas como gastos del periodo. |
| Resultado operativo de caja | Ingresos propios cobrados menos gastos propios pagados; los anticipos y otras variaciones de activo se muestran por separado. |
| Cuentas pendientes | Saldo de obligaciones abiertas en la fecha de corte, distinguiendo cobro, pago y compromisos con terceros. |
| Morosidad | Saldo de obligaciones del prestatario vencidas y no cubiertas a la fecha de corte; mostrar también número de operaciones afectadas y antigüedad. |
| Anticipos de inversionistas | Importe de adelantos con recursos propios, recuperaciones y saldo pendiente por periodo y operación. |
| Capital colocado | Principal de operaciones efectivamente desembolsadas dentro del periodo; principal intermediado, separado del flujo propio. |
| Cartera hipotecaria vigente | Principal pendiente de operaciones vigentes a la fecha de corte; mostrar créditos vencidos con saldo y estado. |
| Inversiones | Aportes y principal por inversionista, operación, estado y periodo, con derechos de cobro y liquidaciones registradas. |
| Comisiones | Comisión de colocación bruta, participación de asesor, participación propia e ingreso mensual de intermediación. Mostrar obligación, cobro y pago por separado. |
| Clientes activos | Clientes con al menos un servicio, suscripción, proyecto o crédito vigente a la fecha de corte, sin duplicar personas por servicio. |
| Nuevas contrataciones | Contratos o suscripciones formalizados en el periodo; mostrar clientes nuevos por separado. |
| Campañas | Prospectos, oportunidades ganadas, tasa de conversión, costo por prospecto y costo por contratación cuando el costo de campaña esté disponible. |
| Avance de proyectos | Porcentaje de hitos ponderados completados o tareas completadas, con fecha de corte. |
| Productividad | Actividades completadas, cumplimiento de tareas/vencimientos, atenciones y resultados por área y responsable. Presentar métricas apropiadas a cada tipo de trabajo. |

Se propone exportar los reportes autorizados a Excel y PDF. Las diferencias de definición con los documentos contables oficiales se resolverán con la persona responsable de contabilidad antes de usar los reportes como soporte de decisiones fiscales.

## 11. Criterios de alcance antes de emitir el blueprint

- La cobertura del principal ante incumplimiento dependerá de las condiciones de cada contrato; se configura al formalizar y registra en el CRM con su evidencia.
- Alta pública confirmada. Se propone que el asesor consulte únicamente las asignaciones propias, con creación de prospectos habilitable por un permiso específico, si el propietario decide concederlo en el futuro.
- Contabilidad general y fiscal interna para ambas empresas y clientes contables, régimen por RUC, presentación manual y carga documental por personal autorizado. Se difieren módulos completos de planillas e inventario operativo, conservando hechos contables y activos fijos. Los libros e informes los gestiona el personal interno.
- Se propone generar propuestas, cronogramas PDF y exportaciones a PDF/Excel en los reportes autorizados.
- Las reglas económicas concretas (tasas, gastos, plazos, penalidades y momento de cobro) se prepararán mediante catálogos y configuración por el propietario, según su instrucción. Los mecanismos propuestos y sus límites deberán ser aprobados como parte del diseño global.
