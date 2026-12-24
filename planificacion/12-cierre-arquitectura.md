# CRM Breicorp — Cierre de decisiones de arquitectura (Gate A)

Estado: arquitectura y plan aprobados expresamente por el propietario. Verificación técnica aislada autorizada. Blueprint en ../blueprints/crm-breicorp/blueprint.md.

## 1. Alcance de la solución

- CRM interno único de Breicorp y Breicorp Capital. Separación por empresa para operaciones, finanzas y presupuestos, vistas consolidadas autorizadas.
- Contabilidad integral y tributaria por RUC de las dos empresas y clientes contables, con permisos internos por contribuyente. Plan contable/periodos, partida doble, compras/ventas, libros/estados, activos fijos, papeles de trabajo y archivos electrónicos. La emisión de comprobantes permanece en el SaaS actual y la presentación a SUNAT es manual, revisada por el responsable contable.
- Portal externo exclusivo de Breicorp Capital para solicitantes y prestatarios con garantía hipotecaria e inversionistas. Asesores y colaboradores podrán ser internos o externos, mediante una asignación autorizada.
- Red de oportunidades hipotecarias con revisión y aprobación previa de Breicorp Capital. Se construye en sprint específico y se comprueba con datos ficticios. Activación en producción condicionada a la validación de la modalidad regulatoria, que el propietario informó que está evaluando. Este requisito de lanzamiento se conserva como una dependencia operativa.
- Gestiones comerciales, marketing, contratos, SaaS, proyectos digitales, servicios profesionales, finanzas y reportes incluidos. Se mantienen fuera de la primera versión la emisión electrónica propia, conexión/presentación automática a SUNAT, integración automática WhatsApp/SaaS/bancos, portales de clientes no hipotecarios, cálculo integral de nóminas, control operativo de inventarios, chat/comentarios públicos y transferencias iniciadas directamente desde el CRM.

## 2. Reglas y decisiones de negocio

| Área | Decisión propuesta |
| --- | --- |
| Identidad | Registro público de Capital por correo y código de acceso de un solo uso. Cuentas internas con correo y contraseña, recuperación mediante correo verificado y MFA de los perfiles privilegiados. Verificación progresiva de identidad mediante evidencia y revisión del personal antes de habilitar acciones sensibles. Una persona puede solicitar ambos perfiles. Cuentas de empleados y colaboradores por alta administrativa. |
| Autorización | Propietarios con alcance a ambas empresas y aprobación individual; personal limitado por empresa, departamento, asignación y acción; clientes externos por relación propia; asesores, internos o externos, solo con sus asignaciones y permisos autorizados. MFA para propietarios y trabajadores con aprobación o movimientos sensibles. |
| Catálogo de oportunidades | Estados de revisión y publicación controlados. El inversionista habilitado expresa interés indicando importe; la manifestación no constituye inversión formal o reserva automática. Solo el equipo autorizado asigna participaciones; la suma confirmada respeta el objetivo. Publicación sensible condicionada a la revisión regulatoria. |
| Crédito | Interés mensual y devolución del principal al vencimiento, con reglas configurables por contrato. Se conservan versiones de condiciones aplicadas. Los inversionistas tienen aporte y tasa individual. Cobertura de principal ante incumplimiento según contrato. Breicorp adelanta intereses a inversionistas en mora con fondos propios y registra recuperación. |
| Tesorería y contabilidad | Registros manuales de pagos, transferencias, compras/ventas y documentación; movimientos confirmados mediante transacciones y correcciones trazables. El módulo contable utiliza cuentas y reglas de contabilización aprobadas; cada evento de origen tiene referencia única para evitar duplicados. |
| Tarifas y políticas | Configuración vacía de producción. Interés, reparto, comisión, asesor, plazo, gastos, mora, penalidades, prórrogas y pagos anticipados/parciales son valores o reglas estructuradas administrables. Las opciones de cálculo, redondeo, asignación y condiciones de modificación se describen en [03-reglas-financiamiento.md](03-reglas-financiamiento.md). |
| Datos | Operaciones y relaciones por empresa/contribuyente, identificadores UUID, moneda base PEN, fechas de negocio de Lima; importes exactos y auditoría. Archivo de registros y reversos en operaciones confirmadas, conservando documentos y datos según políticas vigentes. |
| Documentos | Generar propuestas y cronogramas PDF, exportar reportes PDF/Excel y formatos tributarios aplicables. Contratos firmados y constancias se cargan como archivos privados. Contenido legal, reglas fiscales y plantillas aprobados por sus responsables antes de usar datos reales. |
| Indicadores | Todos los indicadores solicitados, con filtros de empresa, periodo, área y recurso, datos de origen verificables. Separación de fondos de terceros, efectivo propio, anticipos pendientes y resultados contables. Las definiciones se encuentran en [07-especificacion-funcional.md](07-especificacion-funcional.md). |

## 3. Stack, experiencia y operación

| Capa | Elección recomendada |
| --- | --- |
| Aplicación | Next.js App Router, TypeScript, React; monolito modular y lógica de servidor por dominio. |
| UI | Tailwind CSS, componentes accesibles de shadcn/ui, diseño responsive; formularios, tablas, filtros y gráficos reutilizables. |
| Validación y formularios | Zod y React Hook Form cuando corresponda. |
| Datos e identidad | Supabase PostgreSQL, Auth, Storage privado, SDK de Supabase y cliente SSR compatible; políticas RLS y autorización de servidor. |
| Migraciones y dinero | Migraciones SQL versionadas por Supabase CLI, funciones transaccionales para operaciones monetarias, operaciones contables y publicación concurrente. |
| Reportes | Gráficos accesibles, generación PDF y Excel en servidor según permisos. Se verificarán las librerías exactas y compatibilidad al generar el blueprint. |
| Pruebas | Vitest, Playwright y pruebas de integridad/seguridad de base de datos sobre PostgreSQL local de prueba. |
| Alojamiento | Vercel con plan comercial y Supabase de producción con respaldos; entornos separados, All Deploy. |

La interfaz interna será minimalista, moderna y corporativa, con colores claros y acentos naranja. El portal de Capital utilizará la referencia visual del propietario, con opción de interfaz oscura, acento naranja y navegación adecuada a móvil. Se priorizarán accesibilidad, velocidad y controles de estado. Véase [05-diseno-visual.md](05-diseno-visual.md).

Capacidad propuesta de ensayo: 10 000 personas, 100 000 registros de operación y 50 sesiones concurrentes de prueba, con métricas y paginación; archivos de hasta 25 MB inicialmente, configurables. Son objetivos de prueba y se revisarán según la carga real. Respaldo diario de base y archivos, objetivos iniciales RPO 24 h y RTO 8 h sujetos a verificación y al plan. Evaluar región de São Paulo de Supabase, ubicación de procesamiento y privacidad antes de crear producción. Dominio de la aplicación se concretará durante el despliegue.

## 4. Plan de construcción y requisitos de lanzamiento

El plan incorpora 15 sprints de implementación, además del Sprint 0. El catálogo de oportunidades tiene su propio sprint (13) antes de consolidar reportes y puesta en producción. Los criterios del sprint y las pruebas de lanzamiento distinguen un entorno ficticio de la habilitación de operaciones reales.

Activar tarifas, regímenes fiscales, reglas contables y legales requiere datos y validación de los responsables de Breicorp. Se admite crecer por módulos conforme se creen áreas. No se contratarán planes ni se publicará producción dentro del Sprint 0.

## 5. Confirmación

El propietario aprobó el alcance y la arquitectura, el registro OTP y la verificación progresiva, las asignaciones de asesores y el flujo de oportunidades previa aprobación de Capital. Autorizó la instalación y las pruebas en una carpeta temporal independiente y base local ficticia. La red se habilitará en producción tras validar la modalidad regulatoria.
