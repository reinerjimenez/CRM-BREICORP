# Backlog por sprints — CRM Breicorp

Estado: planificación aprobada y backlog técnico emitido en [tasks.json](../blueprints/crm-breicorp/tasks.json). Los pasos de implementación permanecen pendientes.

## Sprint 0 — Cierre de planificación

- [x] S0.1. Completar el catálogo de requisitos, procesos y reglas de negocio. Verificar que cada requisito tenga identificador, responsable, criterio de aceptación y resolución de decisiones pendientes.
- [x] S0.2. Cerrar arquitectura, modelo de datos, permisos, diseño visual, capacidad y riesgos. Verificación mediante revisión de compatibilidad y validación por el propietario.
- [x] S0.3. Generar y auditar el blueprint de The Architect. Comprobar que el orden de construcción, las dependencias y comandos de verificación estén completos; obtener aprobación de planificación.

## Sprint 1 — Fundamentos e identidad (depende de 0)

- [x] S1.1. Preparar repositorio, herramientas autorizadas (ECC, Superpowers, Agent Skills), dependencias y entornos. Verificación: proyecto base compila, dependencias versionadas y secretos fuera del control de versiones.
- [ ] S1.2. Autenticación, registro público de Capital y cuentas. Verificación: alta, verificación, recuperación, aislamiento de registros existentes y acceso privado.
- [ ] S1.3. Gestionar empresas, áreas, roles, asignaciones y auditoría. Verificación: propietario autorizado ve ambas empresas, usuario de área recibe únicamente los recursos asignados y las modificaciones quedan trazadas.
- [ ] S1.4. Implementar navegación y componentes visuales accesibles. Verificación: navegación y formularios de referencia en móvil, tablet y escritorio, con pruebas de teclado.

## Sprint 2 — CRM comercial y marketing (depende de 1)

- [ ] S2.1. Directorio de personas y empresas, contactos y consulta. Verificación: identificación y prevención de duplicados, relaciones y búsquedas restringidas al perfil.
- [ ] S2.2. Oportunidades, prospectos, actividades y responsables. Verificación: recorrido de un prospecto hasta contratación o cierre documentado.
- [ ] S2.3. Campañas, origen, seguimiento y registro manual. Verificación: oportunidad vinculada a campaña, actividades y datos iniciales con entradas válidas e inválidas.

## Sprint 3 — Administración financiera (depende de 1 y 2)

- [ ] S3.1. Caja, bancos, cuentas y categorías por empresa. Verificación: dos empresas con saldos independientes y consulta consolidada autorizada.
- [ ] S3.2. Registro de ingresos, gastos, cuentas por cobrar/pagar, comprobantes y conciliación. Verificación: movimientos exactos, trazabilidad y corrección sin duplicar saldos.
- [ ] S3.3. Presupuestos y seguimiento. Verificación: comparación entre presupuesto y ejecución por categoría, empresa y periodo.

**Control del hito:** [ ] CRM comercial y administración financiera revisados con propietarios y permisos probados.

## Sprint 4 — Contabilidad general multi-RUC (depende de 1–3)

- [ ] S4.1. Contribuyentes, regímenes, permisos por RUC, plan de cuentas y periodos. Verificación: aislamiento por contribuyente y reglas vigentes.
- [ ] S4.2. Hechos económicos, documentos, asientos de partida doble, saldos iniciales y contabilización. Verificación: asientos equilibrados, origen único, reversos trazables.
- [ ] S4.3. Compras, ventas, comprobantes y conciliación. Verificación: registros conciliados con asientos y documentos, previniendo duplicados.
- [ ] S4.4. Activos fijos, depreciaciones, provisiones y hechos de planillas e inventarios. Verificación: cálculos con reglas aprobadas, historial preservado.
- [ ] S4.5. Diario, mayor, balance de comprobación y estados financieros. Verificación: cifras reproducibles desde los asientos.

## Sprint 5 — Contabilidad tributaria y cierre (depende de 4)

- [ ] S5.1. Configurar regímenes y reglas tributarias versionadas. Verificación: selección por vigencia y contribuyente.
- [ ] S5.2. Preparar papeles de trabajo, libros y archivos electrónicos. Verificación: formato aplicable revisado con datos de prueba.
- [ ] S5.3. Revisión, exportación, vencimientos, presentación manual, constancias y cierres. Verificación: evidencia de presentación y protección de periodos cerrados.

**Control del hito:** [ ] Contabilidad integral y registros fiscales revisados y conciliados.


## Sprint 6 — Configuración y simulador hipotecario (depende de 2 y 3)

- [ ] S6.1. Configurador vacío de tasas, rangos, plazos, gastos, comisiones y políticas. Verificación: validar rangos, campos, vigencia y cambios sin reconfigurar operaciones formalizadas.
- [ ] S6.2. Motor monetario del solicitante y condiciones de inversión. Verificación: la configuración de ejemplo para S/ 50 000 devuelve S/ 2 500 de interés total, S/ 2 000 de inversionista y S/ 500 de empresa; validar límites de rangos y casos de redondeo.
- [ ] S6.3. Comisiones, gastos y propuestas. Verificación: reparto S/ 1 000 + S/ 1 000 con asesor, totalidad para la empresa sin asesor y gastos notariales S/ 750 solo si así se configura; propuestas y vistas separadas por actor.
- [ ] S6.4. Configurar condiciones de penalidad, pago parcial/anticipado y ampliación. Verificación: las opciones aprobadas tienen validaciones y se preserva la versión de reglas aplicada.

## Sprint 7 — Expedientes y precolocación (depende de 2 y 6)

- [ ] S7.1. Solicitud de crédito, documentación, titularidad, inmuebles y tasaciones. Verificación: expediente con propietarios múltiples, evidencia de conformidad y controles de avance.
- [ ] S7.2. Red de inversionistas y asesores, negociación y asignación de operaciones. Verificación: prospectos, participantes, aportes y relaciones válidas por crédito y asesor.
- [ ] S7.3. Propuestas, aprobación y formalización documental. Verificación: propietario autorizado aprueba, operación conserva las condiciones aceptadas y documentos se protegen mediante permisos.

## Sprint 8 — Activación y cronogramas (depende de 3, 6 y 7)

- [ ] S8.1. Registrar participaciones de uno o más inversionistas. Verificación: suma de aportes y principal, distribución validada según las condiciones de la operación.
- [ ] S8.2. Registrar formalización, evidencia de desembolso y activación. Verificación: condiciones requeridas y documentos aprobados antes de activar el préstamo; principal intermediado identificado correctamente.
- [ ] S8.3. Generar cronogramas contractuales de intereses y principal al vencimiento. Verificación: fechas, importes y sumatorias, individualización de derechos de cobro, cambios aprobados con historial intacto.

## Sprint 9 — Cobros, liquidaciones y anticipos (depende de 3–5 y 8)

- [ ] S9.1. Registrar pagos de prestatarios y cuentas pendientes. Verificación: pagos normales, parciales, anticipados, atrasos y penalidades conforme a reglas configuradas y validadas.
- [ ] S9.2. Liquidar inversionistas y comisiones de asesor. Verificación: movimientos independientes, importes contractuales, conciliación y ausencia de duplicación en reintentos.
- [ ] S9.3. Registrar pagos a inversionistas con fondos propios y recuperaciones. Verificación: con deuda mensual de S/ 2 500 sin cobro, se registra el adelanto de S/ 2 000 y queda pendiente la obligación del prestatario; posterior recuperación no duplica ingresos ni pagos.
- [ ] S9.4. Gestionar prórrogas, cancelaciones, ajustes, devoluciones y anticipos de principal autorizados por contrato. Verificación: cambios aprobados con trazabilidad y balances consistentes antes y después de las modificaciones.

**Control del hito:** [ ] Flujo hipotecario validado desde solicitud hasta liquidación, incluyendo casos de mora y participación múltiple.

## Sprint 10 — SaaS de facturación (depende de 2–5)

- [ ] S10.1. Catálogo de planes y suscripciones, clientes, fechas y condiciones. Verificación: contratación, renovación y suspensión conforme a reglas aprobadas.
- [ ] S10.2. Pagos y cuentas pendientes del SaaS. Verificación: una renovación refleja saldo, ingreso o pendiente según el pago registrado y su relación con caja/bancos.
- [ ] S10.3. Seguimiento de soporte. Verificación: solicitud, responsable, estado y resolución asociados al servicio.

## Sprint 11 — Desarrollo digital y servicios profesionales (depende de 2–5)

- [ ] S11.1. Cotizaciones, contratos y responsables de proyectos. Verificación: una oportunidad aprobada se transforma en proyecto con alcance y condiciones registradas.
- [ ] S11.2. Tareas, hitos, avance, entregables y cobros de proyectos. Verificación: trazabilidad de entregas y avance respaldado por tareas/hitos y movimientos, incluidos pagos parciales.
- [ ] S11.3. Contratos, ejecución, documentos y seguimiento de servicios profesionales. Verificación: flujo de solicitud a entrega y cobro con permisos por área.

**Control del hito:** [ ] Flujos internos de ambas empresas conectados y probados.

## Sprint 12 — Portal de Breicorp Capital (depende de 1 y 7–9)

- [ ] S12.1. Portal de solicitantes y prestatarios de Capital. Verificación: solicitud, inmueble, documentos, observaciones, contrato, estado y pago propios.
- [ ] S12.2. Portal del inversionista. Verificación: registro y verificación, propuestas asignadas, aporte, tasa contractual, cronograma, pagos y documentos autorizados.
- [ ] S12.3. Portal del asesor interno/externo autorizado. Verificación: prospectos, créditos y comisiones asignadas; únicamente acciones habilitadas por su permiso.
- [ ] S12.4. Validar navegación responsive, accesibilidad y protección de documentos externos. Verificación: pruebas con cuentas independientes, archivos privados, rutas y enlaces directos.

## Sprint 13 — Red de oportunidades hipotecarias (depende de 7–9 y 12)

- [ ] S13.1. Preparar fichas, revisión y aprobación de Breicorp Capital; control de publicación y versiones. Verificación: una ficha sin aprobar no puede publicarse, y los datos privados no se exponen.
- [ ] S13.2. Catálogo, navegación de oportunidades y filtros para inversionistas verificados. Verificación: solo oportunidades aprobadas y autorizadas, y rutas denegadas con módulo deshabilitado.
- [ ] S13.3. Manifestaciones de interés, asignación aprobada, cupos y concurrencia. Verificación: un interés no formaliza ni reserva fondos automáticamente; el importe asignado nunca excede el objetivo.
- [ ] S13.4. Control de habilitación regulatoria y operativa del catálogo y sus flujos. Verificación: prueba con datos ficticios, historial de aprobaciones y publicación real condicionada a la validación documentada.


## Sprint 14 — Reportes gerenciales (depende de 2–13)

- [ ] S14.1. Indicadores financieros por empresa y consolidados. Verificación: comparación de ingresos, gastos, rentabilidad y presupuesto con datos de prueba conciliados.
- [ ] S14.2. Reportes de cartera, morosidad, capital colocado, inversiones, comisiones y anticipos. Verificación: cálculo de totales y vencimientos conforme a sus fuentes.
- [ ] S14.3. Reportes de clientes, nuevas contrataciones, campañas, proyectos y productividad. Verificación: filtros y cifras coinciden con registros de cada ámbito.
- [ ] S14.4. Consultas, exportaciones y permisos de reportes según el diseño aprobado. Verificación: filtros y totales consistentes, datos restringidos según usuario.

**Control del hito:** [ ] Portales y reportes aceptados con datos de prueba.

## Sprint 15 — Calidad, piloto y despliegue (depende de 1–14)

- [ ] S15.1. Ejecutar pruebas integrales de negocio, seguridad, permisos, concurrencia financiera, accesibilidad y rendimiento. Verificación: resultados documentados con datos de prueba y corrección de fallos bloqueantes.
- [ ] S15.2. Verificar respaldo y restauración de base de datos y documentos, carga inicial y criterios de continuidad. Verificación: restauración en entorno de prueba y conciliación de los registros recuperados.
- [ ] S15.3. Piloto con usuarios internos y externos de prueba. Verificación: aceptación de los flujos críticos, capacitación y corrección de incidencias.
- [ ] S15.4. Ejecutar All Deploy, auditoría y verificación previa a producción. Publicación después de aprobación correspondiente; verificación de URLs, accesos y plan de recuperación.

**Control final:** [ ] Alcance aprobado completo, verificaciones superadas, documentación y puesta en marcha validadas.




