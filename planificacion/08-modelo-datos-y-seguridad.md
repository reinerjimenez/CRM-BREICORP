# CRM Breicorp — Modelo de datos, permisos y requisitos técnicos

Estado: propuesta de diseño previa al blueprint. Los nombres de entidades son nombres de diseño, no tablas existentes. El proyecto parte desde cero; el esquema y contratos técnicos completos se emitirán tras aprobar las decisiones de arquitectura.

## 1. Principios de organización

- Una organización operativa con dos entidades empresariales. Los datos de gestión, las relaciones comerciales y los movimientos financieros propios conservan el identificador de la empresa responsable. Los propietarios pueden consultar ambas empresas y vistas consolidadas. El módulo contable admite contribuyentes propios y clientes, identificados por RUC, con libros, periodos y permisos independientes; su acceso requiere una asignación explícita y no los convierte en entidades empresariales propias de Breicorp.
- Un directorio de personas y organizaciones permite representar a un mismo titular como cliente, prestatario, inversionista, asesor o contacto, aplicando una autorización por relación y finalidad.
- Las operaciones confirmadas y documentos firmados conservan historial. Las modificaciones posteriores se gestionan como revisiones explícitas o movimientos de reverso, según el caso.
- El CRM tendrá una base de datos propia en PostgreSQL de Supabase y utilizará Supabase Auth como proveedor de identidad. El código de servidor y las políticas de Row Level Security (RLS) verificarán el alcance del usuario.

## 2. Modelo conceptual de entidades

### Organización, identidad y permisos

| Entidad | Datos principales y relaciones |
| --- | --- |
| `companies` | Identificador, razón social, identificación fiscal, nombre comercial, moneda base, estado. |
| `departments` | Empresa o ámbito organizativo, nombre, área superior opcional, estado. |
| `profiles` | Identidad de Supabase Auth, persona vinculada, nombre, estado de acceso, preferencias y fecha de alta. |
| `roles`, `permissions`, `role_permissions` | Rol y conjunto de acciones autorizadas por recurso. Catálogo de permisos explícito. |
| `role_assignments` | Usuario, rol, empresa, área, restricciones de asignación y vigencia. Un usuario puede tener varias asignaciones. |
| `portal_memberships` | Usuario externo, persona u organización autorizada, tipo de relación y estado. El acceso se comprueba con la relación del recurso. |
| `accounting_assignments` | Trabajador contable autorizado, contribuyente/RUC, alcance de lectura, preparación, revisión o emisión, estado y vigencia. |
| `audit_events` | Actor, empresa, acción, recurso, identificador, fecha UTC, metadatos necesarios y referencia de solicitud. Historial de solo adición. |
| `notifications` | Usuario responsable, tipo, recurso, fecha de vencimiento, prioridad, estado y fecha de lectura. |

### Relaciones comerciales y marketing

| Entidad | Datos principales y relaciones |
| --- | --- |
| `parties` | Identidad de la persona natural o jurídica; nombres, tipo y número de documento normalizado, estado y datos de contacto permitidos. |
| `party_relationships` | Persona u organización, empresa, clase de relación comercial, responsable, estado y finalidad. |
| `contact_channels` | Persona, tipo de canal, valor normalizado, contacto principal y preferencias de contacto. |
| `consent_records` | Persona, empresa, finalidad, versión del aviso, base de tratamiento registrada, fecha, evidencia y estado. |
| `leads` | Empresa, interesado, línea, campaña, origen, responsable, asesor cuando corresponda, etapa, fechas y próxima acción. |
| `opportunities` | Prospecto, línea, propuesta, responsable, importe estimado, etapa, cierre y motivo. |
| `activities` | Recurso origen, responsable, canal/tipo, fecha, vencimiento, estado, resultado y notas autorizadas. |
| `campaigns` | Empresa, canal, objetivo, periodo, costo y estado. |

### Servicios de Breicorp

| Entidad | Datos principales y relaciones |
| --- | --- |
| `service_catalog` | Empresa, línea, tipo de servicio, nombre, estado y condiciones comerciales de referencia. |
| `service_contracts` | Empresa, cliente, oportunidad, servicio, condiciones, responsables, vigencia, contrato y estado. |
| `contract_revisions` | Contrato, revisión, condiciones aceptadas, fecha de vigencia, aprobador y evidencia. |
| `billing_schedules` | Contrato, periodicidad, cuotas, fechas, moneda y condiciones de cobro. |
| `saas_plans` | Servicio, precio, periodo y condiciones de referencia administrables. |
| `saas_subscriptions` | Contrato, plan, vigencia, condición efectiva y estado operativo. |
| `support_tickets` | Cliente, servicio, responsable, prioridad, estado y evidencia de resolución. |
| `digital_projects` | Contrato, responsable, fechas, presupuesto, estado y avance derivado. |
| `project_milestones`, `project_tasks` | Proyecto, elemento, responsable, fechas, peso o tipo, estado y evidencia. |
| `professional_cases` | Contrato, diagnóstico, responsable, etapa, fechas y entregables. |
| `deliverables` | Contrato/proyecto/caso, elemento entregable, fecha, responsable, resultado y evidencia autorizada. |

### Breicorp Capital

| Entidad | Datos principales y relaciones |
| --- | --- |
| `loan_rate_cards` | Empresa, nombre, versión, vigencia, estado y aprobación. |
| `loan_rate_tiers` | Tarifario, límites de importe, moneda, tasas, comisión, plazos y regla vigente aplicable. |
| `loan_fee_rules` | Tarifario/tramo, concepto, base, tipo fijo o porcentual, responsable, beneficiario y momento de cobro. |
| `loan_payment_policies` | Versión de reglas para vencimientos, penalidades, días de gracia, pagos parciales, prórrogas y cancelación anticipada. |
| `loan_simulations` | Solicitud, tarifa y política utilizadas, entrada, resultados, fecha, creador y revisión. |
| `loan_applications` | Prospecto/solicitante, evaluación, monto, responsable, estado, vinculaciones y decisiones. |
| `properties` | Inmueble, dirección/ubicación, tipo, partida registral, estado de revisión y datos permitidos del bien. |
| `property_owners` | Inmueble, titular, relación y participación si se conoce. |
| `property_consents` | Expediente, titular, conformidad, fecha, revisor y evidencia. |
| `appraisals` | Inmueble, expediente, importe de tasación, moneda, fecha, responsable y documento. |
| `investors` | Relación de inversionista, estado, preferencias de aporte y datos contractuales permitidos. |
| `advisors` | Relación de asesor, estado, acceso y asignaciones. |
| `loan_proposals` | Expediente, versión de condiciones, vigencia y estado comercial. |
| `loan_agreement_versions` | Revisión aprobada del préstamo, términos negociados, política de pagos y tasas congeladas, evidencia y vigencia. |
| `loans` | Expediente aprobado, prestatario, principal, moneda, estado, fecha de activación y vencimiento. |
| `loan_participations` | Crédito, inversionista, principal aportado, tasa contractual y condiciones de pago individuales. |
| `loan_guarantees` | Crédito, inmueble, evidencias de formalización, estado y fechas. |
| `principal_events` | Crédito, participación cuando corresponde, tipo desembolso/devolución, importe, fecha, partes involucradas, referencia y evidencia. |
| `loan_periods` | Crédito, número de periodo, inicio, vencimiento, principal base, condiciones vigentes y estado. |
| `commission_entitlements` | Crédito, beneficiario, asesor si corresponde, concepto, base, porcentaje, importe, estado y obligación vinculada. |
| `investor_advances` | Crédito, participación, periodo, pago con fondos propios, saldo por recuperar, evidencia y estado. |
| `advance_recoveries` | Anticipo, asignación de cobro recuperado, importe, fecha y responsable. |
| `loan_amendments` | Crédito, clase de cambio, condiciones previas/nuevas, fecha, aprobación y evidencia. |

### Finanzas y documentos

| Entidad | Datos principales y relaciones |
| --- | --- |
| `cash_accounts` | Empresa, clase caja/banco, moneda, referencia administrativa y estado. |
| `financial_categories` | Empresa, categoría, línea, tipo y jerarquía. |
| `financial_obligations` | Empresa, recurso origen, parte, tipo/beneficiario, vuelta o periodo, fecha de devengo/vencimiento, moneda, importe y estado derivado de asignaciones. |
| `financial_transactions` | Empresa, tipo, fecha efectiva, concepto, estado, referencia, actor y clave única de solicitud para evitar duplicados. |
| `financial_entries` | Transacción, cuenta, clasificación, dirección, importe y moneda. Una transacción puede contener varios movimientos relacionados y equilibrados según su tipo. |
| `payment_allocations` | Movimiento/obligación, importe aplicado, fecha, evidencia y reverso relacionado. |
| `reconciliations` | Cuenta, periodo, saldo declarado/documental, responsable, diferencias y estado. |
| `reconciliation_items` | Conciliación, movimiento registrado y referencia externa o diferencia observada. |
| `budgets`, `budget_items` | Empresa, periodo, área/categoría, importe aprobado, moneda, versión y estado. |
| `documents` | Empresa, origen, clase documental, clasificación, nombre, tipo, tamaño, objeto de storage, versión, huella, fecha y autor. |
| `document_access` | Documento, relación específica o permiso que autoriza su consulta, estado y vigencia. |
| `document_templates` | Tipo de propuesta, cronograma o reporte, versión aprobada, contenido administrable y estado. |
| `privacy_requests` | Empresa, titular, tipo de solicitud sobre datos personales, fecha, responsable, estado y evidencia de atención. |

El blueprint precisará cada relación, restricción y tipo lógico. Se propone utilizar relaciones explícitas con claves foráneas o tablas de asociación por dominio para garantizar integridad; los vínculos genéricos de auditoría y actividad no deberán convertirse en una vía para acceder a recursos sin permiso.

## 3. Invariantes y consistencia de datos

| Regla | Control esperado |
| --- | --- |
| Identidad | Identificadores UUID; documentos normalizados con validación por tipo y duplicados gestionados por el propietario. Los correos de identidad se verifican al activar cuentas. |
| Separación empresarial | Cada entidad operativa posee `company_id` o una relación obligatoria a una entidad con empresa inequívoca. Los cruces entre empresas se autorizan de forma explícita. |
| Separación contable multi-RUC | Cada asiento, documento fiscal, cierre, libro y obligación tributaria posee `accounting_entity_id` o una relación obligatoria al contribuyente, con control de acceso por asignación. Los reportes internos de Breicorp no agregan saldos de clientes contables. |
| Dinero | Importe exacto en unidades menores o PostgreSQL `numeric` de precisión fija; cálculos con aritmética decimal y sin valores flotantes. Tasas y porcentajes configurados con precisión explícita. |
| Calendario | Fecha empresarial en `America/Lima`; eventos y auditoría en UTC. Calendario y fechas contractuales se guardan y versionan. |
| Tarifas | Una regla activa por combinación de moneda, rango y vigencia; detectar solapamientos. Ninguna cotización válida si falta una regla obligatoria. |
| Créditos | Principal de participaciones igual al principal aprobado antes de desembolso; cada participación tiene condiciones propias y no se replica al cambiar el tarifario. |
| Cobranza | Una asignación no excede el monto disponible ni el saldo de la obligación, salvo registro explícito de saldo no aplicado. Pagos/cobros, comisiones, gastos y fondos de terceros se distinguen. |
| Transacciones | Una operación de registro monetario se confirma de forma atómica con movimientos, aplicaciones y auditoría. Usar clave de idempotencia y restricciones de unicidad para evitar duplicados. |
| Correcciones | Pagos y movimientos confirmados se revierten con registro relacionado; condiciones contractuales se modifican en revisiones aprobadas. No se reescribe la historia ya conciliada. |
| Archivos | Cada objeto de almacenamiento está vinculado a metadatos y permiso de acceso verificable; validar tipo, tamaño, autorización y relación antes de descargar. |
| Conservación y baja | Catálogos y registros operativos no utilizados pueden archivarse. Datos con historial financiero, contratos u obligaciones requieren un tratamiento de conservación y corrección documentado conforme a la política aprobada. |

## 4. Matriz preliminar de autorización

| Rol | Consulta | Creación y actualización | Aprobación y finanzas |
| --- | --- | --- | --- |
| CEO/administrador autorizado | Ambas empresas, módulos y reportes de acuerdo con su responsabilidad. | Todas las acciones administrativas permitidas, incluyendo configuración de roles. | Aprobación individual, validación de tarifarios, créditos, movimientos y correcciones. |
| Marketing | Prospectos, campañas y actividades asignadas o de su área. | Campañas, actividades y prospectos permitidos. | Sin aprobación financiera o acceso global. |
| Desarrollo digital | Proyectos y entregables asignados o del área. | Tareas, hitos, entregables, estado y cotizaciones según permisos. | Sin aprobación de ingresos, desembolsos o caja. |
| Contabilidad SaaS | Clientes, suscripciones, soporte y cobros de su área. | Registrar operaciones de suscripción y evidencias de pagos según permisos. | Los movimientos sensibles requieren facultad asignada y aprobación aplicable. |
| Contabilidad general/tributaria | Contribuyentes propios o clientes RUC expresamente asignados. | Documentos, registros, borradores, libros y papeles de trabajo según permiso otorgado. | Contabilizar, revertir, cerrar, revisar y publicar por RUC únicamente con facultades asignadas y auditadas. |
| Pasante de Administración freelance | Registros administrativos autorizados y actividades delegadas. | Actividades y borradores permitidos. | Sin aprobar, modificar tarifarios o registrar movimientos confirmados sin autorización específica. |
| Solicitante/prestatario Capital | Solicitudes, inmuebles, contratos, obligaciones, pagos, estados y documentos autorizados propios. | Crear cuenta, perfil y solicitud propia, cargar evidencias y subsanar observaciones; condiciones por aprobar. | Sin alterar registros financieros. |
| Cliente de servicio contable | Cliente gestionado por personal interno, sin cuenta de portal. | El trabajador autorizado registra documentos y emite informes por RUC. | Sin acceso externo al CRM. |
| Inversionista | Participaciones, condiciones contractuales propias, cronograma, liquidaciones y documentos autorizados. | Perfil personal y acciones adicionales expresamente aprobadas. | Sin alterar operaciones ni acceder a información interna de otros participantes. |
| Asesor | Prospectos, créditos y comisiones asignados. | Creación de prospecto propio mediante permiso, si el propietario lo aprueba. | Sin aprobar créditos ni modificar comisiones o desembolsos. |

Se propone un catálogo de permisos por acción, recurso y alcance. El acceso efectivo se verifica combinando cuenta activa, rol, empresa, área, contribuyente asignado y relación con el registro. Las comprobaciones negativas probarán que conocer identificadores o invocar directamente una API no permite consultar ni alterar información ajena, incluidas las cuentas de clientes de servicios contables.

## 5. Identidad, sesiones y protección documental

- Supabase Auth como proveedor único. Cuentas individuales y correo verificado, recuperación y revocación de acceso. Registro público para solicitantes e inversionistas de Capital, con verificación progresiva de identidad; el alta de empleados y colaboradores y la asignación de roles son acciones administrativas autorizadas. Una cuenta recién registrada debe permanecer sin vínculos con registros existentes hasta que se valide esa relación.
- MFA obligatorio mediante segundo factor para propietarios y usuarios internos con acciones financieras/administrativas sensibles; MFA disponible para las demás cuentas. La verificación deberá aplicarse en servidor y datos, además de la interfaz.
- Estado de cuenta central y revocación de sesiones aplicados al desactivar usuarios. El cambio de roles requiere aprobación administrativa y queda auditado.
- Autorización por filas a través de RLS y comprobación de permisos a nivel de servidor. Las operaciones que modifican dinero se ejecutarán mediante una entrada de dominio transaccional.
- Documentos privados con descarga autorizada, URL temporal cuando corresponda y comprobación del permiso por recurso. No usar enlaces públicos permanentes para contratos o evidencias privadas. Registro de carga, revisión y acceso a documentos sensibles.
- Evitar credenciales, identificadores completos, archivos o datos financieros en errores, logs, parámetros de URL y herramientas de desarrollo. Secretos exclusivos de los entornos de servidor; los proyectos de prueba usarán datos ficticios.

## 6. Requisitos de privacidad y continuidad

La aplicación contempla datos personales y financieros. Se propone registrar las finalidades y avisos de privacidad, permitir tramitar solicitudes de acceso, rectificación, cancelación y oposición, limitar el tratamiento por rol y finalidad, y mantener procedimientos de gestión de incidencias y conservación. En la puesta en marcha, el responsable de cada empresa deberá verificar el registro de bancos de datos ante la autoridad peruana, las políticas de conservación y las condiciones aplicables al alojamiento y tratamiento por proveedores.

La ANPD publica el Reglamento de la Ley 29733, aprobado por Decreto Supremo 016-2024-JUS, y el procedimiento de inscripción de bancos de datos. La selección de región de Supabase requiere revisión de ubicación y tratamiento transfronterizo. Se propone evaluar São Paulo (Brasil) como región específica disponible y probar latencia; la elección final debe validarse con el responsable de datos y el proveedor antes de crear el entorno real. El sistema deberá contar con un procedimiento de respuesta a incidentes.

Referencias oficiales: [Reglamento de protección de datos personales](https://www.gob.pe/institucion/anpd/normas-legales/6554453-n-016-2024-jus), [Inscripción de bancos de datos](https://www.gob.pe/8060.), [Regiones de Supabase](https://supabase.com/docs/guides/platform/regions), [MFA de Supabase](https://supabase.com/docs/guides/auth/auth-mfa).

## 7. Capacidad y operación propuestas

El volumen real aún no está cuantificado. Se propone dimensionar y verificar progresivamente la aplicación con un conjunto ficticio de al menos 10 000 personas, 100 000 registros operativos y 50 sesiones concurrentes de prueba. Son objetivos de ensayo inicial, no cifras de clientes ni garantías de capacidad sin medición. Usar paginación de servidor, índices por empresa/relación/estado/fecha, consultas agregadas y exportaciones limitadas o procesadas de manera controlada. Medir el comportamiento y aumentar recursos conforme crezca la empresa.

Se propone límite de archivo individual inicial de 25 MB configurable según clasificación, uso y capacidad del proveedor. Subidas directas a almacenamiento privado autorizadas por el servidor; la aplicación verificará los metadatos y el acceso. Definir tamaño de documentos excepcionales y plan de almacenamiento antes de producción.

Objetivos iniciales propuestos de continuidad: respaldos diarios de datos y documentos, recuperación de hasta 24 horas de datos (RPO) y recuperación operativa en hasta 8 horas (RTO) ante un incidente recuperable, sometidos a prueba y revisables según el plan contratado. Entorno de desarrollo/pruebas independiente de producción, backups protegidos y prueba de restauración con datos ficticios.

## 8. Extensión propuesta de Capital

El portal deberá gestionar identidad y estados de verificación, solicitudes de crédito e inmuebles propios, asignación de propuestas a participantes, documentos y medios privados. La red de oportunidades futura requiere recursos específicos de publicación y versiones, revisión, manifestaciones de interés y control de habilitación, sujetos a la validación operativa y regulatoria descrita en [11-portal-hipotecario.md](11-portal-hipotecario.md).

## 9. Datos y permisos que deben confirmarse

La matriz precedente será revisada en el cierre de arquitectura. Se confirmó el registro público de cuentas externas, con vinculación controlada. La nueva contabilidad fiscal requiere un dominio de libros, cuentas, periodos, asientos, documentos e impuestos por contribuyente; se especifica en [10-contabilidad-tributaria.md](10-contabilidad-tributaria.md). Las acciones externas, el alcance fiscal, la política de correcciones y el tratamiento del principal en incumplimiento se resolverán antes del blueprint. Los objetivos de capacidad y continuidad son propuestas que el propietario podrá ajustar cuando confirme el diseño y presupuesto.
