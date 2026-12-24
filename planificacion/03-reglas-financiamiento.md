# CRM Breicorp Capital — Reglas del financiamiento y simulador

Estado: requisitos en análisis. El propietario confirmó que las condiciones se configurarán en el CRM. El documento actualizado de créditos hipotecarios reemplaza como referencia al tarifario de la web pública, que se encuentra desactualizado.

## Modelo confirmado por el propietario

- Breicorp Capital estructura las operaciones y cobra una comisión por colocación.
- Los fondos del préstamo son aportados por inversionistas. El sistema admitirá uno o varios inversionistas por operación.
- Breicorp Capital realiza la cobranza al prestatario y paga oportunamente al inversionista, además de encargarse de la documentación. Se registrarán por separado cobro, liquidación, pago y sus evidencias. Este flujo reemplaza la declaración previa de pago directo.
- Si el prestatario se retrasa, Breicorp Capital paga al inversionista en la fecha correspondiente utilizando recursos propios.
- El propietario indicó que Breicorp Capital actúa como intermediario legal respecto al principal del préstamo. El flujo ordinario propuesto registra la entrega y devolución de principal entre las partes. Ante incumplimiento final, Breicorp Capital cubre el principal únicamente según la condición acordada en cada contrato. El CRM debe admitir cobertura total, parcial o ausencia de compromiso según la cláusula contractual, además del seguimiento de la evidencia y los anticipos propios.
- Los prestatarios pagan intereses mensuales y devuelven el principal al vencimiento.
- El propietario aclaró que Breicorp Capital recibe un punto porcentual mensual sobre el principal, incluido dentro del interés mensual del prestatario. En el ejemplo de una tasa total del 5 %, al inversionista le corresponde el 4 % y a Breicorp Capital el 1 %.
- La comisión única de colocación se reparte por mitades entre el asesor y Breicorp Capital en el ejemplo confirmado. El asesor no participa en el interés mensual de dicha operación. Sin asesor, Breicorp Capital recibe la comisión íntegra.
- Los titulares de un inmueble con dos propietarios deben estar ambos de acuerdo antes de realizar la operación hipotecaria.
- Las condiciones de mora, penalidades, pagos parciales, cancelaciones anticipadas y ampliaciones de plazo se administrarán mediante configuraciones del CRM, sin valores económicos fijos predeterminados.
- Se requiere un simulador que devuelva las condiciones y resultados de la operación con solo introducir el monto solicitado cuando se apliquen las reglas estándar.

## Tarifas de referencia del documento actualizado

Fuente: [CRÉDITOS HIPOTECARIOS — documento compartido por el propietario](https://drive.google.com/file/d/1-IT2qK9VBKrvKLCPulWGOdIlAqZtUFE5/view?usp=drivesdk), página 3 de 6; consultado el 19 de diciembre de 2026.

| Desde (S/) | Hasta (S/) | Límites | Tasa mensual del documento |
| ---: | ---: | --- | ---: |
| 20 000 | 100 000 | Desde incluido; hasta excluido | 5 % |
| 100 000 | 1 000 000 | Ambos incluidos en el rango estándar | 4 % |

- Comisión de colocación indicada en el documento: 4 % del monto del crédito, en un solo pago, adicional a los intereses mensuales.
- Montos superiores a S/ 1 000 000 sujetos a evaluación individual.
- El documento señala la revisión legal y valorización del inmueble y la evaluación de documentación. No contiene importes concretos de notaría, registro o tasación ni plazos por tramo.

Estos valores constituyen una referencia comercial vigente aportada por el propietario. La configuración inicial del CRM comenzará vacía; los propietarios podrán definir y activar su propio tarifario antes de utilizar el simulador.

## Estructura funcional propuesta

### Configuración del tarifario

El simulador incluirá un catálogo administrable de condiciones de financiamiento sin valores económicos predeterminados. Los campos candidatos son: rango de importe y sus límites, tasa mensual total del deudor, distribución de la tasa entre inversionistas y empresa, comisión de colocación, porcentaje de reparto de la comisión entre asesor y empresa, plazo predeterminado y alternativas, gastos de tasación, gastos notariales, gastos de inscripción registral, conceptos adicionales, regla de cálculo de cada gasto, moneda y vigencia.

El tarifario debe validar que los rangos activos no se solapen y que las reglas requeridas para una simulación estén completas. Para cada operación ya acordada se conservarán las condiciones empleadas, de modo que las futuras modificaciones se apliquen a nuevas simulaciones según vigencia. Se propone restringir la activación y modificación de tarifarios a los propietarios.

Se propone un segundo conjunto de reglas administrables que establezca la política de mora, días de gracia, base y periodicidad de penalidades, aplicación de pagos, condiciones de cancelación anticipada y prórrogas. Cada contrato conservará la configuración acordada; cualquier modificación posterior se documentará y aplicará a partir de la fecha aprobada. Los valores comerciales los establecerán los propietarios.

### Remuneración del asesor

El asesor se podrá vincular con una operación. Según el ejemplo del propietario, participa con el 50 % de la comisión única de colocación, y el 50 % restante corresponde a Breicorp Capital. Su remuneración no incluye intereses mensuales. La tasa y distribución serán configurables conforme al requisito de tarifario. Si no existe asesor asociado, Breicorp Capital recibe el 100 % de la comisión configurada. El momento de devengo y pago queda por confirmar.

El asesor podrá acceder a su área del CRM y consultar exclusivamente los prospectos que tenga asignados, sus créditos y sus comisiones. Se requiere validar permisos de creación o edición antes de especificar sus acciones.

### Titularidad del inmueble y conformidad

Una garantía podrá vincularse a varios titulares. Para un inmueble que tiene dos propietarios, se deberá registrar la conformidad de ambos para avanzar con la formalización. Se propone extender el control a todos los titulares cuando existan más de dos, conservar su evidencia y bloquear la formalización mientras haya conformidades pendientes. El propietario deberá validar el mecanismo documental concreto.

### Simulaciones y resultados requeridos

| Perspectiva | Información candidata para validar |
| --- | --- |
| Solicitante / prestatario | Monto solicitado, condiciones, principal aprobado, monto neto a recibir, tasas, plazos, intereses, gastos, calendario y total de obligaciones. |
| Inversionista | Capital aportado, participación, tasa contractual del inversionista, cobros programados, cobros confirmados, intereses y principal pendiente conforme a su propia operación. |
| Breicorp Capital | Comisión por colocación, ingreso mensual por operación, remuneración del asesor, gastos administrados o asumidos por la empresa, ingresos propios, costos propios y resultado de la colocación. |

### Caso de referencia confirmado por el propietario

Crédito por S/ 50 000. La siguiente tabla refleja las condiciones comunicadas por el propietario, como caso de prueba y no como configuración inicial del sistema.

| Concepto | Cálculo | Importe (S/) |
| --- | --- | ---: |
| Principal | Monto solicitado | 50 000,00 |
| Interés mensual del prestatario | 50 000 × 5 % | 2 500,00 |
| Interés mensual del inversionista | 50 000 × 4 % | 2 000,00 |
| Ingreso mensual de Breicorp Capital | 50 000 × 1 % | 500,00 |
| Comisión única de colocación | 50 000 × 4 % | 2 000,00 |
| Participación única del asesor | 2 000 × 50 % | 1 000,00 |
| Participación única de Breicorp Capital | 2 000 × 50 % | 1 000,00 |
| Gastos notariales del ejemplo | Importe indicado | 750,00 |
| Principal a devolver al vencimiento | 50 000 | 50 000,00 |

El interés total mensual de S/ 2 500 concilia con la suma de S/ 2 000 del inversionista y S/ 500 de Breicorp Capital. Breicorp Capital recibe S/ 2 500 del prestatario y liquidará S/ 2 000 al inversionista según la fecha pactada. La comisión de colocación de S/ 2 000 concilia con las dos participaciones de S/ 1 000; para una operación sin asesor, corresponderían S/ 2 000 a Breicorp Capital. Los gastos notariales se identifican por separado; el responsable, beneficiario, momento de pago y tratamiento en el desembolso están pendientes. La duración del crédito no se especificó, por lo que no se define un resultado total acumulado.

Criterio preliminar: cuando se configure el tarifario del ejemplo y se simule S/ 50 000, el sistema deberá devolver exactamente esos importes, diferenciar el ingreso propio de la empresa de los fondos de terceros y mantener las reglas acordadas de la operación.

### Gestión de cobranza y liquidación

1. Registrar el vencimiento y la obligación del prestatario correspondiente al interés mensual total.
2. Registrar el cobro efectivo a Breicorp Capital, con fecha, importe, cuenta y evidencia.
3. Registrar la obligación de liquidar a cada inversionista según su tasa y participación contractual, distinguiéndola del ingreso de intermediación.
4. Registrar el pago efectivo al inversionista y conciliarlo con la obligación correspondiente. Los estados del cobro del prestatario y el pago al inversionista se controlan de forma independiente.
5. En el portal del inversionista se mostrará su propio contrato, tasa, aporte, cronograma y pagos, de acuerdo con los derechos de acceso y documentos autorizados para su relación contractual. La información interna de ingresos y distribución de la empresa permanecerá en las vistas internas habilitadas.

### Atrasos del prestatario y anticipos de Breicorp Capital

El flujo confirmado obliga a distinguir las obligaciones del prestatario, los pagos realizados a los inversionistas y los fondos propios utilizados para cubrir atrasos. El pago al inversionista no dependerá de que se haya registrado antes el cobro al prestatario.

Ejemplo basado en el préstamo de S/ 50 000: si al vencimiento el prestatario no paga los S/ 2 500 de intereses, podrá registrarse el pago de S/ 2 000 al inversionista con cargo a caja o una cuenta bancaria propia de Breicorp Capital. El pago al inversionista quedará conciliado, la deuda del prestatario permanecerá pendiente y el sistema identificará el anticipo de S/ 2 000 para su posterior recuperación. La recuperación deberá evitar contabilizar el anticipo como nuevo ingreso de la empresa o duplicar una liquidación ya realizada. El orden de aplicación, tratamiento de mora y reconocimiento del ingreso de intermediación se validarán dentro del proceso financiero.

El reporte gerencial deberá incluir los vencimientos próximos, montos adelantados por Breicorp Capital, recuperación y saldo de adelantos. Estos registros permitirán conciliar caja y bancos con el saldo de cada operación y distinguir el principal de terceros de los ingresos propios de Breicorp Capital.

Cuando corresponda asumir principal por incumplimiento final, registrar un anticipo propio de categoría principal asociado al préstamo, participación, cláusula que autoriza la cobertura, importe programado o máximo pactado, pago efectivo, saldo por recuperar y evidencia. No inferir cobertura a partir de la mora de intereses ni ejecutar transferencias bancarias desde el sistema. La configuración de cada contrato deberá identificar esa obligación antes de su formalización.

### Verificación del configurador mediante un tarifario de prueba

Los ejemplos siguientes se derivan del folleto y podrán utilizarse como datos de prueba de un tarifario configurado. Son datos de prueba, sin carga automática en la configuración de producción:

| Monto (S/) | Resultado de selección según el ejemplo configurado |
| ---: | --- |
| 19 999,99 | Sin tramo válido en el ejemplo. |
| 20 000 | Tramo de 5 % mensual. |
| 99 999,99 | Tramo de 5 % mensual. |
| 100 000 | Tramo de 4 % mensual. |
| 1 000 000 | Tramo de 4 % mensual. |
| 1 000 000,01 | Evaluación individual. |

## Decisiones de configuración para la aprobación final

- El tarifario de producción, incluidos plazos, costos y límites, lo configurarán los propietarios dentro del software.
- El propietario configurará redondeo de negocio de acuerdo con el método exacto indicado en la propuesta técnica y los conceptos/impuestos aplicables con el contador responsable.
- Las condiciones de mora, pagos anticipados, ampliación de plazo y pagos parciales serán configurables mediante políticas estructuradas. El cronograma estándar de interés mensual con principal al vencimiento está confirmado.
- El momento de cobro de la comisión, los costos asociados y el momento de devengo/pago de la remuneración del asesor serán condiciones configurables según la operación. Se propone habilitar el pago de comisión del asesor después de constatar el cobro correspondiente.
- La política de cobertura del principal por incumplimiento final deberá quedar explícita en el contrato (total, parcial o inexistente). El pago puntual de intereses con recursos propios ante retraso permanece confirmado.
- El reparto de obligaciones y cobros entre inversionistas se calculará a partir del importe y las condiciones contractuales por participante.
- Cada titular registra conformidad y evidencia documental; la formalización se bloquea hasta completar las conformidades requeridas.

Las reglas funcionales y criterios de configuración se someterán a la aprobación final del propietario. Las cifras concretas quedan como datos administrables y no dependen de futuras modificaciones del software.

## Propuesta de cierre de reglas configurables

Los siguientes mecanismos permiten implementar la instrucción del propietario de definir sus condiciones dentro del CRM. No constituyen un tarifario de producción ni fijan tasas comerciales o fiscales. Se someterán a su aprobación junto con el blueprint.

| Tema | Mecanismo propuesto |
| --- | --- |
| Precisión | Importes en céntimos y porcentajes decimales exactos; redondeo a dos decimales mediante una regla común de cálculo. Las diferencias residuales por distribución se aplican de forma determinista y trazable a la última participación para conservar las sumas. |
| Interés estándar | Interés del prestatario = principal base del periodo × tasa mensual contractual del prestatario. Interés de cada inversionista = principal aportado pendiente × su tasa mensual contractual. Ingreso mensual de intermediación = interés total del prestatario menos intereses de inversionistas, conciliado con la tasa o regla de intermediación configurada. El simulador rechaza una distribución inconsistente. |
| Plazos y fechas | Configurar plazo, fecha de desembolso y primera fecha de vencimiento. Generar los vencimientos mensuales en el día pactado y, cuando no exista ese día en un mes, aplicar el último día de dicho mes salvo condición distinta aprobada. El principal pendiente vence al vencimiento contractual. |
| Colocación | Comisión única de importe fijo o porcentaje del principal según tarifario; registrar obligación, cobro efectivo y distribución. Permitir cobrar en el momento configurado o acordado, con fecha, método y evidencia. |
| Asesor | Vincular al asesor y calcular la remuneración configurada (el caso confirmado usa 50 % de comisión de colocación). Sin asesor, 100 % de la comisión para la empresa. Se propone que el pago al asesor se habilite tras confirmar el cobro de la comisión que lo financia, según condición aprobada. |
| Gastos e impuestos | Conceptos configurados por tramo u operación, monto fijo o porcentaje con base explícita, responsable, beneficiario, condición de cobro, y si se incluyen o se adicionan al importe mostrado. El responsable de contabilidad validará los conceptos e impuestos aplicables antes de activarlos. |
| Mora y penalidades | Políticas versionadas con días de gracia, base de cálculo, valor fijo o porcentaje, periodicidad y límite opcional. Sin política activa para un crédito, el CRM muestra la mora pero no calcula una penalidad sin acuerdo aprobado. |
| Pago parcial | Registrar monto recibido, periodo y aplicación a obligaciones; el orden de imputación se define en la política contractual, con asignación revisable antes de confirmar. Un remanente se registra explícitamente como saldo no aplicado. |
| Pago anticipado | Registrar amortización parcial o devolución total de principal con evidencia. Si el contrato admite pagos anticipados, generar un calendario revisado a partir de la fecha aprobada; conservar el calendario histórico y su versión. |
| Prórroga | Registrar solicitud, aprobación, evidencia y nueva fecha de vencimiento; versionar condiciones y recalcular únicamente obligaciones futuras afectadas por el acuerdo. |
| Recuperación de anticipos | Asociar cada pago de fondos propios al derecho de cobro del inversionista y periodo. Al recibir el pago tardío, aplicar según la regla aprobada y recuperar el anticipo relativo a la parte de interés del inversionista ya liquidada, evitando un segundo pago por la misma obligación. |
| Múltiples inversionistas | Aportación y tasa por participante. Antes de activar una operación, la suma de aportaciones coincide con el principal. Si todos tienen la misma tasa, los intereses se distribuyen proporcionalmente al aporte; si las tasas difieren, se calcula el derecho de cobro individual según su contrato y se concilia la suma con el interés total del prestatario. |
| Cobertura del principal | Campo contractual obligatorio que indique si Breicorp Capital está obligada a cubrir principal total, parcial o ningún importe. Si corresponde cobertura, registrar el anticipo de principal y su recuperación como obligaciones y movimientos propios autorizados separados del interés. |
| Aprobaciones y conformidades | Registrar conformidad de cada titular del inmueble, fecha, tipo de evidencia y revisor. El paso a formalización está condicionado a completar las conformidades y la lista de documentos requerida. La aprobación individual de un propietario autorizado de Breicorp Capital se registra por separado. |
| Cambios históricos | Las condiciones efectivas quedan asociadas a la versión aprobada del contrato. Se permitirá un nuevo acuerdo con vigencia definida y evidencia, revisando solo las obligaciones afectadas sin reescribir cobros o liquidaciones confirmados. |

### Casos de verificación adicionales

| Caso de prueba ficticio | Resultado esperado |
| --- | --- |
| S/ 50 000 con dos inversionistas, aportes de S/ 30 000 y S/ 20 000, tasa contractual de 4 % para ambos y tasa de prestatario de 5 % | Interés del prestatario S/ 2 500; los derechos de cobro individuales son S/ 1 200 y S/ 800; la participación mensual de la empresa es S/ 500. |
| Una operación del ejemplo ya formalizada y luego se activa un tarifario nuevo | Las propuestas posteriores usan la tarifa que corresponda por vigencia; las condiciones y cuotas formalizadas del ejemplo conservan su versión. |
| Aporte de inversionistas no coincide con principal aprobado | El expediente no puede quedar habilitado para el desembolso hasta corregir el importe o los aportes. |
| Préstamo con dos titulares, uno sin conformidad documentada | El expediente queda pendiente de formalización e identifica el requisito faltante. |
| Prestamista con derecho mensual de S/ 2 000 pagado por Breicorp Capital sin cobro al prestatario | Registrar anticipo, saldo del prestatario pendiente y liquidación del inversionista cubierta. El cobro posterior recupera el anticipo conforme a la regla aprobada, sin una liquidación duplicada. |
| Se reintenta registrar el mismo cobro confirmado | El saldo, los movimientos y los derechos de cobro permanecen sin duplicaciones. |
| No hay tarifas configuradas | El simulador devuelve un estado de configuración incompleta y señala la regla que falta; un propietario puede configurarla. |
