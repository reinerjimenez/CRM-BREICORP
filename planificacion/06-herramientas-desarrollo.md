# CRM Breicorp — Herramientas y metodología de desarrollo

Estado: plan confirmado por el propietario para la etapa posterior a la aprobación de la especificación. Se verificaron los repositorios solicitados el 19 de diciembre de 2026. Se comprobarán instalación, versión y compatibilidad cuando comience la ejecución, respetando la configuración existente de Codex.

## Herramientas solicitadas

| Herramienta | Responsabilidad principal | Momento de uso |
| --- | --- | --- |
| [The Architect](https://github.com/soyenriquerocha/the-architect) | Entrevista, especificación integral, decisiones de arquitectura, criterios de aceptación y blueprint. | Planificación antes del desarrollo. Clon local disponible. |
| [ECC](https://github.com/affaan-m/ecc) | Habilidades de ingeniería, investigación, seguridad, contexto y revisión para el agente de desarrollo. | Preparación de desarrollo y todos los sprints. Usar preferentemente la integración nativa de Codex cuando sea compatible. |
| [Superpowers](https://github.com/obra/superpowers) | Refinar el plan, dividir tareas, desarrollo guiado por pruebas, revisión y depuración sistemática. | Inicio y ejecución de cada sprint. |
| [Agent Skills](https://github.com/addyosmani/agent-skills) | Estándares de especificación, implementación incremental, APIs, calidad, pruebas, seguridad y publicación. | Durante todo el ciclo de desarrollo. Hay habilidades locales con nombres compatibles; se verificará su procedencia y versión antes de decidir si se instala el paquete adicional. |
| UI UX Pro Max | Sistema de diseño, UX de tablas y formularios, accesibilidad y diseño adaptable. | Diseño visual y sprints con interfaz. Disponible y utilizado durante la planificación visual. |
| Emil Design Engineering, frontend-design, frontend-ui-engineering | Detalles de interacción, consistencia de interfaz y calidad visual. | Diseño e implementación frontend. Habilidades locales disponibles. |
| [All Deploy](https://github.com/soyenriquerocha/all-deploy) | Auditoría previa, preparación de entorno, despliegue a Vercel, validación y recuperación. | Entornos de prueba, candidato de lanzamiento y producción autorizada. Clon local disponible. |

## Herramientas opcionales

| Herramienta | Decisión propuesta |
| --- | --- |
| [Spec Kit](https://github.com/github/spec-kit) | Utilizar cuando una funcionalidad requiera una especificación y desglose adicional. El blueprint de The Architect y los documentos aprobados serán la fuente común de requisitos. |
| [Context7](https://github.com/upstash/context7) | Consultar documentación técnica de las versiones efectivamente utilizadas, especialmente Next.js y Supabase, cuando esté disponible. Verificar referencias críticas con documentación oficial. |

## Preparación al iniciar el desarrollo

1. Confirmar la especificación y el plan por sprints. Seleccionar las habilidades relevantes por tarea.
2. Comprobar qué herramientas y skills están realmente disponibles y su versión. Instalar las faltantes utilizando su integración soportada de Codex, de ser necesario, y documentar el resultado.
3. Conservar las instrucciones globales del proyecto y las configuraciones existentes. Si dos herramientas cubren la misma función, aplicar una secuencia coherente de planificación, pruebas, implementación y revisión.
4. Fijar versiones de las dependencias de software verificadas en el blueprint y crear el proyecto solo al comenzar el primer sprint aprobado.
5. Utilizar control de versiones con un historial ordenado, revisiones de los cambios y entornos de desarrollo y prueba independientes de producción.

La instalación de plugins y sus hooks, los comandos de desarrollo y el despliegue se realizarán en la etapa correspondiente. Las herramientas no sustituyen la revisión de requisitos, los controles de acceso ni las validaciones financieras del propietario.
