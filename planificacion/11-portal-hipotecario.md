# Breicorp Capital — Portal hipotecario y red de oportunidades

Estado: dirección funcional confirmada por el propietario; decisiones de implementación propuestas para la aprobación final de arquitectura. La última instrucción confirma que los únicos clientes externos del CRM son los solicitantes de crédito e inversionistas de Breicorp Capital. El CRM continúa gestionando internamente los clientes de Breicorp, incluido el servicio contable multi-RUC. Los asesores podrán ser internos o externos, con acceso individual y restringido según asignación.

## 1. Propuesta de producto

Se recomienda una plataforma web hipotecaria con una experiencia de navegación semejante a un catálogo de oportunidades, operada y supervisada por el equipo de Breicorp Capital. La imagen compartida por el propietario es una referencia visual para un futuro panel de inversión móvil, con acento naranja, información de inversiones y cobros, oportunidades y navegación inferior. Los montos y rendimientos mostrados en esa imagen son datos ilustrativos, no tarifas, rentabilidades ni datos reales.

El CRM interno es la fuente de verdad de usuarios, expedientes, inmuebles, tasaciones, contratos, pagos, comisiones, obligaciones y documentos. El portal externo consume información autorizada de esas mismas operaciones. Se evita duplicar expedientes entre una red externa y el CRM.

## 2. Público y permisos

| Actor | Funciones propuestas |
| --- | --- |
| Solicitante / prestatario | Crear cuenta, verificar contacto, completar perfil, presentar inmueble y solicitud, adjuntar documentos y fotos privadas, corregir observaciones, consultar estados, propuestas, contratos, cronogramas y pagos propios. |
| Inversionista | Crear cuenta, completar perfil y verificación, expresar necesidades/preferencias de inversión, consultar sus propuestas autorizadas, inversiones formalizadas, contratos, cronogramas, pagos y documentos. En el módulo de oportunidades sujeto a aprobación, explorar fichas autorizadas y expresar interés sin compromiso. |
| Asesor hipotecario | Acceso de colaborador vinculado por Breicorp a su perfil. Puede registrar prospectos propios solo con permiso, consultar sus expedientes asignados, estados y comisiones. No publica, aprueba ni formaliza operaciones. |
| Operaciones de Breicorp Capital | Revisar cuentas y documentos, recibir solicitudes, pedir correcciones, asignar responsables, coordinar evaluación y tasación, preparar propuestas, supervisar disponibilidad de inversionistas y formalización. |
| Responsable de evaluación/administración | Revisión de condiciones y documentos, validación de titularidad/conformidades, autorización de vistas de propuestas, revisión de registros operativos y conciliación según permisos. |
| Propietario (CEO/administrador) | Configura reglas, roles, capacidades y condiciones; aprueba créditos, formalización, publicación autorizada y decisiones sensibles conforme a sus permisos. |

Los roles internos deben poder asignarse a una misma persona durante el crecimiento de la empresa. Los asesores serán internos o externos, según confirmó el propietario. Se propone que Breicorp los invite o active explícitamente como colaboradores, con permisos por asignación, incluidos prospectos y comisiones. Un solicitante puede atribuir un asesor mediante una referencia validada, y el personal autorizado puede registrar o corregir la asociación con auditoría.

## 3. Alta y verificación práctica

Se propone un registro público sencillo, mediante correo y código de un solo uso o enlace de verificación. Al registrarse, la persona selecciona si desea solicitar un crédito o invertir, con posibilidad de solicitar ambos perfiles en la misma cuenta. La verificación de contacto no equivale a verificación de identidad ni aprobación financiera.

- Nivel 1: verificar el contacto y permitir completar un perfil o iniciar una solicitud propia en borrador.
- Nivel 2: aportar únicamente los datos y documentos necesarios para verificar la relación e identidad según el proceso aprobado por Breicorp.
- Nivel 3: revisión del equipo antes de habilitar las acciones que requieren identidad verificada, acceso a propuestas contractuales o participación en una operación.

Estados sugeridos: registrado, contacto verificado, identidad en revisión, observado, verificado, suspendido. Cada expediente conserva evidencia y trazabilidad. El usuario puede subsanar observaciones desde su cuenta. El registro público no concede acceso a expedientes existentes por coincidencias de teléfono, correo, DNI o por cambiar el rol desde el navegador.

## 4. Flujo recomendado del solicitante

1. Registra y verifica su cuenta.
2. Completa datos básicos y solicita financiamiento.
3. Registra inmueble, ciudad/distrito, tipo, monto requerido, destino del financiamiento y fotos; adjunta documentación en almacenamiento privado.
4. Revisa el resumen y envía la solicitud al equipo de Breicorp Capital.
5. El equipo verifica documentos, titularidad, conformidades, viabilidad y tasación cuando corresponda, solicita correcciones y prepara propuesta.
6. Un propietario autorizado aprueba las condiciones y el nivel de difusión permitido. El solicitante recibe su propuesta y consulta el estado.
7. El equipo coordina la participación de inversionistas, revisa acuerdos, formaliza la garantía y registra evidencia de desembolso.
8. El solicitante consulta su crédito, cuota de interés, cronograma, pagos, documentos y estado de cumplimiento.

Los borradores y expedientes en evaluación no se publican automáticamente.

## 5. Flujo recomendado del inversionista

1. Registra su cuenta y completa la verificación.
2. Declara su rango de inversión, preferencias y datos requeridos para evaluación, según reglas aprobadas.
3. En la primera versión operativa, recibe y consulta propuestas autorizadas que el equipo le asigna y puede solicitar información o manifestar interés en el ámbito permitido.
4. El equipo verifica disponibilidad y condiciones, coordina la formalización con las partes y registra los aportes de cada inversionista.
5. Después del desembolso, el portal muestra aportes, condiciones contractuales, próximos derechos de cobro, pagos efectivamente recibidos y documentos autorizados.
6. Al vencimiento se informa estado de principal y cierre, según la evidencia disponible.

El portal distingue derechos de cobro programados, pagos confirmados, montos pendientes y resultados acumulados. Los indicadores y textos deben reflejar las condiciones contractuales y riesgos de cada inversión, evitando presentar proyecciones como rendimientos garantizados.

## 6. Catálogo de oportunidades hipotecarias

La red de oportunidades presentará fichas aprobadas para inversionistas verificados. El propietario confirmó que Breicorp Capital evaluará y aprobará cada oportunidad antes de publicarla. El solicitante aporta la información, y los inversionistas expresan interés conforme al proceso autorizado. El panel interno será la única entrada habilitada para aprobar y publicar.

Flujo funcional candidato:

- Solicitud privada → evaluación y tasación → ficha de oportunidad preparada por operaciones → revisión y aprobación → publicación conforme al marco autorizado → manifestaciones de interés → evaluación y asignación de participantes → formalización → desembolso → seguimiento y cierre.
- Ficha candidata: tipo de financiamiento, monto, plazo, tasa/condiciones del inversionista, descripción de finalidad, ubicación general, imágenes autorizadas, estado de evaluación, disponibilidad y condiciones/riesgos correspondientes. Se definirá la información mínima exigible según la modalidad legal autorizada.
- Los documentos privados y datos personales se mostrarán únicamente a participantes y responsables con base y permiso aprobados. Una ficha se retira o actualiza por decisiones trazadas; conserva versiones y evidencia.
- Una manifestación de interés no crea por sí misma una inversión ni un contrato. Las reservas, compromisos y desembolsos se definen según el procedimiento autorizado.
- El módulo puede admitir uno o varios inversionistas por operación en el modelo de datos, sujeto a validar que la modalidad de oferta y financiación esté permitida.

Se propone evitar publicaciones automáticas, comentarios públicos, chat directo, negociación sin revisión y transferencias bancarias iniciadas desde la primera versión. Los canales operativos se pueden sustituir o ampliar si la empresa decide y valida un modelo distinto.

## 7. Consideración regulatoria y fases de lanzamiento

La Superintendencia del Mercado de Valores (SMV) describe el financiamiento participativo financiero (FPF) como una actividad en la que una plataforma conecta a quienes requieren financiamiento con inversionistas que buscan retorno. Su modalidad de préstamos está regulada y las sociedades administradoras requieren autorización. La SMV también distingue determinados supuestos, como la intermediación de un único demandante con un único ofertante. La clasificación dependerá de la operación real; un portal restringido a usuarios registrados no determina por sí solo que una actividad esté exenta.

Para la planificación se recomienda:

1. Primera entrega: CRM interno completo y portal Capital para cuentas individuales, presentación y seguimiento de solicitudes, propuestas autorizadas y seguimiento de operaciones propias, sujeto a la revisión del modelo operativo.
2. Sprint específico de catálogo de oportunidades e interacción con inversionistas, implementado y comprobado con datos de prueba. Se requiere revisión legal de la modalidad y de los controles exigibles antes de habilitar difusión, participación o financiación real por medio de la plataforma.
3. El propietario informó que se encuentra evaluando la validación legal y espera un resultado favorable. La validación y permisos aplicables son una condición de habilitación de la funcionalidad real; su resultado se registrará como decisión de lanzamiento. El catálogo permanecerá inactivo en producción hasta que la empresa confirme que cumple las condiciones aplicables.

Referencias consultadas: [SMV — Financiamiento Participativo Financiero](https://www.smv.gob.pe/OrientacionyEducacion/FinanciamientoParticipativo.aspx), [Comunicado SMV sobre alcance de la actividad](https://www.smv.gob.pe/SIMV/Uploads/Comunicado_FPF.pdf), [Reglamento y nota oficial](https://www.gob.pe/institucion/smv/noticias/680518-nota-de-prensa-n-07-2021-smv-aprueba-el-reglamento-de-la-actividad-de-financiamiento-participativo-financiero).

## 8. Modelo conceptual adicional

- Perfil de portal, verificación de contacto e identidad, solicitudes de vinculación, documentación y estados de revisión.
- Solicitudes de crédito y sus inmuebles, titulares, medios, evidencias y observaciones, vinculados a un único expediente interno.
- Preferencias y disponibilidad de inversionistas, asignaciones de propuestas aprobadas y manifestaciones de interés.
- Oportunidades publicadas y versiones, contenido autorizado, estado de publicación, condiciones de habilitación, historial de aprobación, participaciones y disponibilidad.
- Asignaciones de colaboradores, asesores y personal interno, con roles y acciones de acuerdo con los permisos configurados.

El catálogo debe ser un módulo desacoplado del expediente interno y se podrá habilitar cuando estén aprobadas sus condiciones operativas y regulatorias. La autorización por recurso, las publicaciones y sus datos deben comprobarse también en servidor y base de datos.

## 9. Decisiones de cierre

- Confirmado: Breicorp Capital evalúa y aprueba cada oportunidad antes de publicar.
- Confirmado: asesores internos y externos, con perfiles de colaborador asignados por Breicorp.
- Confirmado: evaluación de la modalidad regulatoria en curso. La aprobación concreta es una condición de lanzamiento de la red.
- Aprobado expresamente por el propietario: registro por correo verificado, verificación de identidad progresiva revisada por el equipo, colaboradores dados de alta por la administración y el catálogo desarrollado en un sprint específico, con activación condicionada a la revisión legal.


## 10. Comportamiento operativo del catálogo propuesto

- Estados de publicación: borrador interno, en revisión, aprobado, publicado, pausado, cerrado o retirado. El permiso de aprobación pertenece a un propietario autorizado; los operadores pueden preparar y revisar expedientes conforme a su mandato. La publicación solo es posible cuando exista aprobación, datos autorizados completos y habilitación del módulo.
- Cada manifestación de interés indica cuenta, oportunidad, versión vista, importe de interés, fecha y estado (recibida, en evaluación, aceptada, no aceptada, retirada o vencida). Es una consulta sin compromiso hasta la formalización aprobada.
- Las asignaciones formalizadas y las reservas operativas aprobadas se contabilizan contra el importe objetivo, para impedir sobreasignación con solicitudes concurrentes. Un interés recibido por sí solo no reserva capital. El personal registra la disponibilidad y confirma participantes, y la operación se activa conforme a las condiciones del expediente.
- La ficha y sus documentos se revisan antes de publicación. El contenido visible, los riesgos y las condiciones requeridas estarán definidos por los responsables de negocio y legal para la modalidad autorizada. Los documentos contractuales y financieros se publican por relación y permiso. Se preserva el historial de la información mostrada.
- El catálogo completo se podrá probar con datos ficticios; cuando esté deshabilitado, también se denegarán en servidor y datos las rutas, consultas y operaciones de publicación o manifestación de interés externas. Los portales de seguimiento de contratos propios podrán operar de acuerdo con el alcance permitido.

