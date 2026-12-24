# CRM Breicorp — Contabilidad general y tributaria peruana

Estado: alcance confirmado por el propietario durante el Sprint 0. La contabilidad será para ambas empresas y clientes de servicios contables. Los contribuyentes están en distintos regímenes fiscales, que se configurarán por RUC y vigencia. La emisión de comprobantes se mantiene en el SaaS actual; el CRM preparará libros, declaraciones de referencia y archivos para revisión y presentación manual por el contador.

## 1. Objetivo y alcance propuesto

Gestionar la contabilidad de los contribuyentes autorizados dentro del CRM, desde el registro de documentos y hechos económicos, asientos por partida doble, libros contables, conciliaciones, cierres y estados financieros hasta papeles de trabajo tributarios, calendario de obligaciones y archivos electrónicos que correspondan.

El Plan Contable General Empresarial (PCGE) aprobado por el Consejo Normativo de Contabilidad es una referencia oficial para el diseño del catálogo. El sistema deberá permitir seleccionar, adaptar y versionar las cuentas conforme a las necesidades y obligaciones del contribuyente. Las reglas fiscales aplicables varían según el régimen, periodo, naturaleza de la operación y requisitos del contribuyente. Cada configuración deberá validarse por la persona responsable de contabilidad antes de su aplicación.

## 2. Entidades y configuración por RUC

| Entidad propuesta | Responsabilidad |
| --- | --- |
| `accounting_entities` | Contribuyente, RUC, razón social, moneda funcional, empresa/cliente autorizado y estado. |
| `tax_regime_history` | Régimen tributario, fecha de vigencia, configuración y responsable de aprobación por contribuyente. |
| `fiscal_periods` | Ejercicio, periodo, fechas, estado abierto/en revisión/cerrado y responsables. |
| `chart_of_accounts_versions` | Versiones de plan contable por contribuyente y vigencia. |
| `accounting_accounts` | Código PCGE, nombre, jerarquía, naturaleza y capacidad de consolidación. |
| `accounting_dimensions` | Centro, área, línea o proyecto, con relaciones para análisis gerencial. |
| `tax_rules` | Concepto, vigencia, base, tasa, tratamiento, régimen, fuente normativa y aprobación. |
| `tax_document_types` | Catálogo de tipos de comprobantes, identificación, moneda y tratamiento configurado. |
| `exchange_rate_records` | Fecha, monedas, tasa, fuente y evidencia cuando existan operaciones en moneda extranjera. |

Cada contribuyente tendrá su propia numeración, periodos, asientos, libros, reglas de tributación y cierre. No se mezclarán registros de contribuyentes diferentes. La dirección podrá consultar resultados consolidados de gestión de sus propias empresas conservando la separación documental y tributaria de cada RUC.

Se incorporan clientes contables como contribuyentes externos independientes de las dos empresas propias. El propietario administrará la asignación de cada RUC a trabajadores contables autorizados. Cada contribuyente podrá tener una relación contractual de servicio con Breicorp, sin que el saldo contable del cliente forme parte de los resultados propios de Breicorp. La configuración de los distintos regímenes será un dato obligatorio y versionado por RUC; no se asumirá un régimen común ni un tarifario fiscal por defecto.

## 3. Libro diario y contabilidad general

1. Registrar saldos iniciales de un periodo aprobado, con cuentas, moneda, importes, referencia de origen y evidencia.
2. Registrar hechos económicos y documentos (ventas, compras, pagos, cobros, movimientos de caja/bancos, comisiones, gastos, provisiones y ajustes), con sus fechas, parte, naturaleza y concepto.
3. Generar un borrador de asiento desde un hecho económico operativo cuando exista una regla de contabilización aprobada. Las reglas deberán mapear categorías y tipos de operaciones a cuentas/contrapartidas, tratamientos tributarios y dimensiones. Permitir revisar y completar el asiento antes de contabilizarlo.
4. Verificar antes de confirmar que débitos y créditos coinciden, las cuentas existen y están activas, el periodo está abierto y la distribución es coherente. La confirmación debe ser atómica y mantener una referencia única al hecho económico de origen.
5. Mantener los asientos confirmados de forma histórica. Las correcciones se realizan mediante reverso y registro de ajuste relacionado, con permiso y auditoría.
6. Generar Libro Diario, Libro Mayor y Balance de Comprobación desde los asientos confirmados. Habilitar filtros autorizados por fecha, cuenta, centro y contribuyente.
7. Realizar cierre de periodo con conciliaciones, pendientes, ajustes y revisión de la persona autorizada. Una reapertura requiere aprobación, motivo y auditoría, preservando los reportes de cierre anteriores.

Entidades propuestas: `journal_entries`, `journal_lines`, `accounting_events`, `posting_rule_versions`, `posting_rules`, `period_closures` y `closing_snapshots`.

## 4. Documentos, compras, ventas y conciliación

- Registrar tipo de comprobante, serie, número, fecha de emisión, proveedor/cliente, documento de identidad, moneda, tipo de cambio si corresponde, bases, tributos, total, condición de pago y documento de referencia para notas de crédito/débito.
- Vincular el comprobante con la operación comercial, servicio o gasto y con su asiento. Validar duplicados por reglas de identificación aplicables y registrar las correcciones de forma trazable.
- Permitir importar manualmente información que corresponda a archivos o comprobantes registrados por el contador, según los formatos que se aprueben. Guardar XML/PDF de comprobantes y constancias cuando las aporte el responsable. La emisión de comprobantes permanece en el SaaS existente; el CRM recibe y concilia los datos aportados manualmente.
- Mantener registro de compras y ventas por RUC y periodo, conciliado con cuentas contables y documentos. Identificar documentos pendientes de revisión, inconsistencias y diferencias.
- Reutilizar los movimientos de caja y bancos del módulo financiero como hechos económicos que alimentan la contabilidad. Confrontar extractos aportados por el responsable, partidas conciliadas y diferencias, evitando duplicar un mismo movimiento entre el módulo financiero y contabilidad.

## 5. Estados financieros y libros

Se propone generar, para el contribuyente y la obligación que correspondan: diario, mayor, caja y bancos, inventarios y balances, compras, ventas, asientos de apertura y cierre, balance de comprobación, estado de situación financiera, estado de resultados, flujo de efectivo y demás estados/auxiliares aplicables. Se contemplarán cuentas por cobrar y pagar, activos fijos, depreciaciones/amortizaciones, provisiones y ajustes según necesidades contables confirmadas.

Los reportes financieros deben diferenciar registro administrativo/tesorería y contabilización fiscal. Un reporte de gestión que muestra caja cobrada representa un criterio diferente del resultado contable basado en ingresos y gastos registrados conforme a la política aplicable. Cada informe contendrá su periodo y fuente de datos y permitirá rastrear importes hasta asientos y documentos autorizados.

## 6. Obligaciones tributarias y SUNAT

El sistema deberá mantener reglas versionadas — por régimen, fecha, tipo de operación y obligación — y un expediente mensual o anual con papeles de trabajo revisables. Según el ámbito aprobado, incluirá IGV, renta empresarial mensual y anual, retenciones, percepciones, detracciones, ITAN u otras obligaciones aplicables, registro de pagos y vencimientos, saldos a favor y ajustes.

SUNAT opera el Sistema Integrado de Registros Electrónicos (SIRE) para el Registro de Compras Electrónico (RCE) y el Registro de Ventas e Ingresos Electrónico (RVIE). Publica estructuras de archivos y especificaciones API que pueden actualizarse. El CRM mantendrá la versión del formato utilizado cuando se implementen archivos electrónicos. Para otros libros electrónicos se seguirá el formato vigente aplicable. El propietario confirmó que la primera versión preparará archivos y papeles de trabajo para revisión/presentación manual y conservará la emisión de comprobantes en el SaaS. La conexión y presentación automática no forman parte del alcance actual.

Flujo propuesto: seleccionar contribuyente/periodo → validar registros y diferencias → generar libros y papel de trabajo → revisión contable → aprobación → exportación → presentación manual por el contador → registro de constancia y obligación de pago → cierre. Una declaración o registro se considera presentado solo con evidencia explícita de la presentación.

Entidades propuestas: `tax_obligations`, `tax_workpapers`, `tax_calculation_lines`, `tax_filings`, `tax_filing_evidence`, `electronic_book_exports`, `electronic_book_imports` y `tax_payment_records`.

## 7. Particularidades de Breicorp Capital

Las transacciones hipotecarias requieren mapeo contable coherente con los contratos y la actividad de intermediación. Registrar y distinguir las comisiones propias, el importe cobrado que debe liquidarse a inversionistas, fondos propios adelantados, recuperaciones, gastos notariales que correspondan a cada parte y movimientos de principal de terceros. El tratamiento tributario, documentación y reconocimiento contable de cada concepto se definirá con el responsable de contabilidad de Breicorp Capital, conservando trazabilidad a la operación.

## 8. Permisos contables

Se propone un área de contabilidad con perfiles separados de preparador, revisor y aprobador según permisos. Un propietario autorizado podrá ejercer estas funciones. El permiso se restringe por contribuyente, ámbito y acción: ver libros, preparar borradores, registrar comprobantes, contabilizar, revertir, cerrar periodo, generar archivos, revisar declaraciones, aprobar y registrar presentación. Toda acción sensible queda auditada.

Por la última instrucción, los clientes contables no tendrán cuenta externa del CRM. El personal autorizado recibirá comprobantes y documentos por los canales habituales y los cargará a una bandeja de revisión asociada a su RUC y periodo. La carga conserva autor, fecha, archivo, clasificación, estado recibido/en revisión/aceptado/observado y motivo de observación. El contador revisará y asociará cada documento validado a un registro contable, evitando contabilizaciones automáticas por la sola carga de archivo. Los registros de libros, asientos y declaraciones serán controlados por trabajadores contables autorizados.

## 8.1 Activos fijos y hechos económicos complementarios

Se confirma el módulo de activos fijos. Cada bien debe vincularse al RUC, cuenta contable, comprobante, fecha y costo de adquisición, estado, método y regla de depreciación aprobada, vida útil o tasa conforme a la configuración validada, depreciación acumulada, saldo, ajustes y baja. Los cálculos generarán borradores de asiento verificables, distinguiendo la depreciación contable y tributaria cuando corresponda según las reglas aprobadas por el contador. Se conservarán revisiones y evidencias, evitando recalcular periodos cerrados sin autorización.

Provisiones y amortizaciones tendrán reglas de cálculo y fechas, con asientos revisables. Planillas e inventarios se registrarán mediante documentos, hechos económicos, obligaciones y asientos. La generación integral de remuneraciones/planillas y el control operativo del stock de clientes se dejan fuera de la primera versión por decisión del propietario.

## 9. Criterios de aceptación iniciales

| Requisito | Verificación |
| --- | --- |
| RF-036 | Dos contribuyentes configurados para pruebas gestionan periodos, plan contable y reglas separados; un asiento creado en uno nunca modifica libros o saldos del otro. |
| RF-037 | Al registrar un hecho económico con integración aprobada, se produce un asiento equilibrado y ligado a su origen. Reintentos no crean un segundo asiento. Un periodo cerrado no admite una contabilización ordinaria. |
| RF-038 | El registro de compra o venta vincula documento con operación, cuenta y tributos; una coincidencia duplicada se identifica antes de confirmar. |
| RF-039 | Los libros aplicables al periodo concilian con asientos confirmados, muestran el contribuyente y respetan formato declarado para la salida. |
| RF-040 | Balance de comprobación equilibrado; estados financieros provienen de saldos de cuentas y ajustes aprobados, con cifras rastreables a los asientos. |
| RF-041 | El cálculo de obligaciones selecciona configuración de régimen/periodo válida y produce un papel de trabajo reproducible. Una regla incompleta se identifica antes de calcular o declarar. |
| RF-042 | La preparación de archivos y constancias utiliza formatos aprobados para el periodo; un registro sin constancia válida no se muestra como presentado. |
| RF-043 | Portal de cliente contable retirado del alcance. El personal autorizado registra documentos e informes de cada contribuyente desde el área interna; el acceso cruzado entre RUC se deniega. |
| RF-044 | Un activo de ejemplo con regla de depreciación aprobada genera el cálculo y asiento de borrador correspondiente al periodo; el sistema preserva saldos y depreciación histórica. Los hechos de planillas e inventarios se registran y concilian como información contable. |

## 10. Decisiones abiertas de alcance

- Confirmado: ambas empresas y clientes contables, con distintos regímenes configurables por contribuyente y vigencia.
- Confirmado: preparación de libros, declaraciones y archivos para revisión/presentación manual, emisión de comprobantes en SaaS. Se registrarán las evidencias de declaración/pago en el CRM.
- Última decisión: se retira el portal externo de clientes contables, conservando el ingreso de comprobantes y generación de reportes por personal interno. Se gestionarán activos fijos y depreciación, provisiones y registro contable de planillas e inventarios. Los módulos completos de cálculo de nóminas y control de stock están fuera del alcance inicial.
- El catálogo PCGE, los impuestos y los tratamientos de operaciones se validarán contra fuentes oficiales y por el responsable contable antes de activar cualquier regla real en producción. El blueprint debe especificar la estructura, no fijar cifras o condiciones tributarias variables sin esa validación.

## Fuentes oficiales consultadas

- [Plan Contable General Empresarial — MEF](https://mef.gob.pe/es/consejo-normativo-de-contabilidad/pcge).
- [Regímenes tributarios — SUNAT](https://emprender.sunat.gob.pe/ruc/regimenes-tributarios-mype/regimenes-tributarios).
- [Libros y registros electrónicos — SUNAT](https://emprender.sunat.gob.pe/comprobantes-libros/registros-libros-electronicos/otros-libros).
- [SIRE — SUNAT](https://sire.sunat.gob.pe/).
- [Estructura de archivos SIRE](https://cpe.sunat.gob.pe/estructura-de-archivos).
- [Modalidades de conexión a SIRE](https://cpe.sunat.gob.pe/node/158).
- [IGV — SUNAT](https://emprender.sunat.gob.pe/principales-impuestos/impuesto-general-las-ventas-igv/impuesto-general-las-ventas).
