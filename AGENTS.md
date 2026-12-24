# CRM Breicorp — Instrucciones del proyecto

Usa el blueprint de The Architect y sus tareas en blueprints/crm-breicorp. Desarrolla solo después de la autorización correspondiente del usuario. Lee las instrucciones globales de desarrollo y conserva las decisiones aprobadas.

- Verifica procesos, datos y dependencias antes de editar; reutiliza lógica y limita el cambio al alcance.
- Prohibido ejecutar acciones destructivas, instalar dependencias, modificar infraestructura o escribir directamente en una base de datos sin la autorización específica que corresponda. Las pruebas de base usan únicamente un entorno local aislado con datos ficticios y autorización de la sesión.
- No expongas secretos, datos personales o financieros. Aplica autorización en servidor y RLS a las consultas; las operaciones financieras son transaccionales, auditadas e idempotentes.
- Consulta el sprint y el epic de la tarea. Escribe pruebas para criterios críticos, ejecuta verificaciones y registra resultados. Corrige fallos antes de marcar una tarea finalizada.
- Usa ECC, Superpowers y Agent Skills en la ejecución; UI UX Pro Max y las habilidades frontend existentes para interfaz. Spec Kit y Context7 son auxiliares opcionales. All Deploy se utiliza en la etapa de publicación autorizada.
- El catálogo de oportunidades de Capital debe quedar deshabilitado para operaciones reales hasta que consten las condiciones de habilitación aprobadas.
- Entrega en español los archivos afectados, pruebas reales, resultados y pendientes. No declares éxito si una comprobación no se ejecutó o falló.
