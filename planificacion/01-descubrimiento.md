# CRM Breicorp — Descubrimiento

Estado: descubrimiento completado; análisis de requisitos en curso. Fecha de inicio: 19 de diciembre de 2026.

## Objetivo

Definir y validar los requisitos de un CRM para la operación conjunta de Breicorp y Breicorp Capital antes de implementar el software. El propietario indicó que ambas empresas operan desde la misma oficina y desea una solución útil y sostenible a largo plazo.

## Información obtenida

| Tema | Información | Estado |
| --- | --- | --- |
| Operación conjunta | Breicorp y Breicorp Capital comparten oficina, según el propietario. | Confirmado por el propietario |
| Breicorp | Ofrece software empresarial, facturación electrónica, automatización, desarrollo digital y servicios profesionales. | Sitio corporativo consultado |
| Breicorp Capital | Intermediación y estructuración de financiamientos respaldados por inmuebles, con atención a solicitantes e inversionistas. Su sitio identifica a Breicorp Capital E.I.R.L. (RUC 20616643623). | Sitio corporativo consultado con éxito |
| Proyecto | CRM nuevo desde cero. No existe un CRM anterior. | Confirmado por el propietario |
| Equipo | Seis personas: marketing (1), desarrollo de plataformas digitales (1), contabilidad del SaaS (2), propietario que ejerce CEO y administración (1), y pasante de Administración freelance (1). Se prevé ampliar las áreas conforme crezca la empresa. | Confirmado por el propietario |
| Tipo de solución | Aplicación corporativa para la operación interna de ambas empresas y portal de Breicorp Capital para solicitantes de crédito e inversionistas. | Confirmado por el propietario |
| Objetivo operativo | Mejorar el control de la operación empresarial y encontrar oportunidades de solución y mejora mediante reportes. | Confirmado por el propietario |
| Alcance de Breicorp Capital | Gestión integral de expedientes, tasaciones, contratos, desembolsos, cronogramas de pagos, cobranzas, comisiones y liquidaciones a inversionistas. | Confirmado por el propietario |

## Portafolio y procesos publicados

### Breicorp

- Comercialización de software empresarial de facturación electrónica y gestión por suscripción, con demostraciones, capacitación y soporte.
- Proyectos de desarrollo de plataformas digitales y automatización, con alcance definido por cliente.
- Servicios profesionales empresariales en finanzas, contabilidad, consultoría, orientación legal y formalización. Se anuncia un proceso de diagnóstico, propuesta, ejecución y seguimiento.

### Breicorp Capital

- Financiamiento con garantía hipotecaria para personas y empresas. El sitio publica importes desde S/ 20 000 hasta S/ 1 000 000, con evaluación individual para importes superiores.
- Participación de inversionistas en operaciones privadas respaldadas por inmuebles, con condiciones definidas por operación.
- La empresa se presenta como intermediaria y estructuradora de operaciones de financiamiento. La propuesta identifica al prestamista y los documentos establecen las partes, las condiciones y la garantía.
- Flujo publicado de financiamiento: consulta, revisión del caso e inmueble, tasación cuando corresponda, propuesta de condiciones, formalización y desembolso sujeto al cumplimiento de lo acordado.
- Se contemplan el acompañamiento documental, la coordinación de cronogramas y las liquidaciones de las operaciones.
- Los formularios públicos preparan consultas para WhatsApp. El de financiamiento contiene datos de contacto, monto, ubicación y tipo de inmueble. El de inversión contiene datos de contacto y capital aproximado. Según la política de privacidad del sitio, se requiere aceptación expresa y los formularios actuales no guardan esos datos en una base de datos propia.

El propietario confirmó posteriormente que las condiciones comerciales publicadas en la web están desactualizadas y aportó el [documento actualizado de créditos hipotecarios](https://drive.google.com/file/d/1-IT2qK9VBKrvKLCPulWGOdIlAqZtUFE5/view?usp=drivesdk). El simulador utilizará exclusivamente el tarifario que se configure y active dentro del CRM. Véase [03-reglas-financiamiento.md](03-reglas-financiamiento.md).

### Implicaciones preliminares para el CRM

Se identifica una posible gestión compartida de personas, empresas, contactos y actividades, con procesos diferenciados para suscripciones, proyectos de desarrollo, servicios profesionales, solicitudes de financiamiento e inversionistas. Se confirmó que las operaciones de financiamiento se gestionarán hasta su etapa posterior al desembolso. El alcance de los procesos restantes, las reglas de pagos y liquidaciones y la visibilidad entre ambas empresas siguen sujetos a la entrevista.

## Metodología

Se utiliza The Architect 2.6.0, revisión `40b57bd`, en su modalidad de clonación local, adaptada a Codex. La herramienta está disponible en `.tools/the-architect/`.

1. Descubrir la visión, usuarios, operaciones y sistemas existentes.
2. Profundizar en procesos, datos, reglas de negocio, permisos, integraciones y requisitos no funcionales.
3. Presentar la arquitectura y el alcance de la primera versión para aprobación, incluyendo riesgos y decisiones pendientes.
4. Generar y auditar la especificación técnica, con criterios de aceptación, plan de construcción y verificaciones por etapa.

La arquitectura, las funcionalidades y la tecnología se decidirán con base en los requisitos validados. El desarrollo del CRM está pendiente de la aprobación de la planificación.

## Primera ronda de entrevista (respuestas)

1. El CRM parte desde cero. No existe un sistema CRM anterior.
2. El propietario solicitó consultar directamente el sitio de Breicorp Capital. Se accedió con éxito y se documentó su portafolio y flujo comercial.
3. El equipo está formado por seis personas; inicialmente se especificaron cinco puestos.

## Segunda ronda de entrevista (respuestas)

1. Se identificó el perfil de administrador/propietario y se confirmó el acceso para el personal interno, clientes e inversionistas. En una aclaración posterior, el propietario indicó que actualmente él mismo ocupa los cargos de CEO y administrador.
2. El propósito es aumentar el control de la operación empresarial e identificar soluciones y mejoras a través de reportes. Las prioridades concretas de la primera versión se definirán en el análisis.
3. Sí, Breicorp Capital gestionará expedientes, tasaciones, contratos, desembolsos, cronogramas de pagos, cobranzas, comisiones y liquidaciones a inversionistas.

## Resultado del descubrimiento

Proyecto nuevo para uso operativo real. Clasificación de The Architect: herramienta interna como solución principal y aplicación web hipotecaria de Breicorp Capital como superficie secundaria, con su propia audiencia y reglas de acceso. El análisis se continúa en [02-requerimientos.md](02-requerimientos.md).

## Referencias

- [Breicorp](https://breicorp.com.pe/)
- [Breicorp Capital](https://www.breicorpcapital.pe/)
- [Financiamiento con garantía hipotecaria](https://www.breicorpcapital.pe/prestamos-garantia-hipotecaria)
- [Inversionistas](https://www.breicorpcapital.pe/inversionistas)
- [Política de privacidad de Breicorp Capital](https://www.breicorpcapital.pe/politica-de-privacidad)
- [The Architect](https://github.com/soyenriquerocha/the-architect)
