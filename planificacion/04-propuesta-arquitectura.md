# CRM Breicorp — Propuesta de arquitectura técnica

Estado: borrador para discusión. La arquitectura definitiva requiere resolver las decisiones pendientes, validar los requisitos y obtener aprobación expresa del propietario.

## Contexto y objetivos de diseño

El CRM centralizará la operación de Breicorp y Breicorp Capital, con un panel interno para sus seis integrantes actuales y portal autenticado de Breicorp Capital para solicitantes e inversionistas y accesos restringidos a colaboradores autorizados. Debe permitir crecimiento de áreas, trabajadores, líneas de negocio y reglas comerciales. Se registrarán los datos manualmente y los procesos se diseñarán en torno al sistema propio.

## Arquitectura recomendada

| Componente | Propuesta | Motivo |
| --- | --- | --- |
| Aplicación web | Next.js con TypeScript y React | Un repositorio y una aplicación adaptable para todos los perfiles, con lógica de servidor y navegación interna. |
| Interfaz | Tailwind CSS y componentes accesibles de una biblioteca compatible con React | Tablas, filtros, formularios y paneles con patrones reutilizables; estilo moderno, corporativo, minimalista y adaptable a todos los dispositivos. |
| Base de datos | Supabase PostgreSQL | Integridad relacional, consultas gerenciales y transacciones para movimientos financieros. |
| Identidad | Supabase Auth | Una identidad por usuario, con sesiones y perfiles propios de la aplicación. |
| Documentos | Supabase Storage, contenedores privados | Archivo de contratos, expedientes, evidencias y comprobantes con autorización basada en la relación del usuario con el recurso. |
| Acceso | Políticas RLS de PostgreSQL y verificación de autorización en servidor | Aislamiento por empresa, área, cliente, inversionista y asesor. |
| Operaciones críticas | Transacciones SQL y funciones de dominio validadas en servidor | Mantener consistentes pagos, recuperaciones, saldos, historial y auditoría. |
| Alojamiento confirmado | Vercel, con plan apto para uso comercial | Integración directa con Next.js y entornos de despliegue previos a producción. |
| Despliegue | All Deploy | Revisar el proyecto, auditar secretos y dependencias, validar entorno de pruebas, verificar producción y documentar recuperación. |

Los proveedores y las capacidades se verificaron en la documentación oficial. Las versiones exactas de dependencias se fijarán en la fase de generación del blueprint tras la aprobación.

## Organización de datos y permisos

- Una organización interna que administra dos entidades empresariales identificadas por separado. La contabilidad de caja, movimientos, presupuestos y reportes de empresa conserva el ámbito de cada entidad.
- Directorio de personas y organizaciones, con relaciones específicas por empresa, servicio, oportunidad o participación en una operación hipotecaria. Las reglas de autorización deben controlar el acceso a dichas relaciones.
- Usuarios y perfiles configurables. El propietario actual puede ejercer CEO y administrador con una sola cuenta personal; en el futuro podrá haber usuarios diferentes, con aprobaciones individuales según sus autorizaciones.
- Cada área interna accede a sus recursos asignados. El portal externo se limita a solicitantes e inversionistas de Breicorp Capital y a colaboradores con permisos específicos. Los datos contables multi-RUC y demás clientes de Breicorp son de gestión interna.
- Las actualizaciones de expedientes, tarifas, pagos, liquidaciones y presupuestos deberán tener trazabilidad del usuario, momento y cambio realizado.

## Dominios operativos

1. Identidad, organizaciones, áreas, permisos y auditoría.
2. Directorio, prospectos, oportunidades, actividades, marketing y comunicaciones registradas.
3. SaaS de facturación, suscripciones, renovaciones, servicios, soporte y cobros.
4. Desarrollo digital, cotizaciones, proyectos, tareas, hitos, entregables y cobros.
5. Servicios profesionales, solicitudes, contratos, seguimiento y cobros.
6. Breicorp Capital, tarifarios, simulaciones, expedientes, garantías, inversionistas, asesores, formalización, desembolsos, cronogramas, cobranza, liquidaciones y anticipos propios.
7. Administración financiera, ingresos y gastos, caja, bancos, presupuestos, conciliación y reportes gerenciales.
8. Contabilidad general y tributaria multi-RUC, exclusivamente para personal autorizado; clientes contables gestionados desde el CRM interno.
9. Portal hipotecario de Breicorp Capital con registro público, solicitudes, verificación, inversiones y documentos propios. La red de oportunidades se planifica como sprint específico, con aprobación previa de Breicorp y habilitación real condicionada a la validación regulatoria en curso, descrita en [11-portal-hipotecario.md](11-portal-hipotecario.md).

Se propone un monolito modular: un sistema web y una base de datos con límites explícitos entre estos dominios. La arquitectura será evolutiva para incorporar módulos nuevos y permitir su separación futura si aparece una necesidad operativa real.

## Despliegue y mantenimiento

All Deploy se descargó en `.tools/all-deploy/` (revisión `5e59288`). El proyecto del CRM está actualmente en fase de planificación. El flujo de la herramienta se incorporará más adelante: repositorio privado con control de versiones, auditoría previa, entorno de pruebas con datos ficticios, comprobación funcional y de permisos, publicación autorizada, comprobación de producción y plan de recuperación. Se validará su compatibilidad con Windows/WSL2 y la CLI de destino en el momento del despliegue.

Supabase alojará proyectos de prueba y producción separados; cada uno tendrá sus propios secretos, datos y reglas de acceso. Se propone respaldar y verificar recuperación tanto de la base de datos como de los archivos privados. Se seleccionarán planes comerciales y límites de recursos adecuados al volumen y a la continuidad del negocio.

El propietario confirmó Vercel como destino web. Se seleccionará el plan apto para uso comercial y se verificará el presupuesto al preparar los entornos. El volumen actual de clientes no está cuantificado; se deberán probar la paginación, los índices, el rendimiento y el almacenamiento con datos representativos, además de observar el volumen real para ajustar recursos según el crecimiento.

El plan de implementación se encuentra en [tasks/plan.md](../tasks/plan.md). La metodología y herramientas para desarrollar y verificar cada sprint se encuentran en [06-herramientas-desarrollo.md](06-herramientas-desarrollo.md).

## Riesgos iniciales que deben resolverse en el diseño

| Riesgo | Control propuesto |
| --- | --- |
| Acceso de externos a expedientes o documentos ajenos | Políticas de acceso por relación, pruebas de aislamiento y protección de archivos, incluyendo enlaces de descarga. |
| Cálculos incorrectos por cambios de tarifas, cobros duplicados o redondeo | Tarifarios versionados, transacciones, validaciones, historial de condiciones acordadas y pruebas con el ejemplo de S/ 50 000. |
| Pagos a inversionistas cubiertos con fondos propios y recuperaciones pendientes | Seguimiento separado de obligación, anticipo y cobro; reportes de morosidad, caja y próximos vencimientos. |
| Pérdida de registros, contratos o evidencia | Respaldos, restauración probada, auditoría y manejo controlado de correcciones. |
| Un proyecto muy amplio demora la adopción | Construcción por módulos verificables y entrega gradual; planificar el alcance completo antes del primer desarrollo. |

## Decisiones pendientes para aprobar la arquitectura

- Plan comercial y presupuesto de los servicios confirmados.
- Objetivos de capacidad representativos, tamaños de documentos, movimientos y necesidades de continuidad.
- Modalidad de alta de cuentas, formato de documentos y notificaciones. La dirección visual está confirmada; su propuesta se describe en [05-diseno-visual.md](05-diseno-visual.md).
- Definiciones de indicadores, flujos de aprobación y permisos por acción, incluyendo asesores y pasante.
- Reglas financieras configurables, tratamiento de cobros y recuperaciones, y evidencia de formalización y devolución de principal.
- Límites de integración, forma de carga manual y alcance de cada etapa de construcción.

## Referencias técnicas

- [Supabase y Next.js](https://supabase.com/docs/guides/getting-started/quickstarts/nextjs)
- [Políticas RLS de Supabase](https://supabase.com/docs/guides/database/postgres/row-level-security)
- [Acceso a archivos en Supabase Storage](https://supabase.com/docs/guides/storage/security/access-control)
- [Respaldos de Supabase](https://supabase.com/docs/guides/platform/backups)
- [Next.js en Vercel](https://vercel.com/docs/frameworks/full-stack/nextjs)
- [Condiciones del plan Vercel Hobby](https://vercel.com/docs/plans/hobby)
- [Next.js en Cloudflare Workers](https://developers.cloudflare.com/workers/framework-guides/web-apps/nextjs/)
- [All Deploy](https://github.com/soyenriquerocha/all-deploy)
