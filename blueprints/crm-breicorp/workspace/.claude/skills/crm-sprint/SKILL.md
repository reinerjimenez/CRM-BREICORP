---
name: crm-sprint
description: Ejecutar tareas del blueprint CRM Breicorp con verificaciones financieras y de autorización.
---

# Validar una tarea del CRM

1. Abrir el epic y la tarea pendiente del archivo tasks.json.
2. Identificar criterios y funciones de dominio existentes; usar herramientas de desarrollo instaladas.
3. Implementar una sola unidad autorizada aplicando autorización de empresa, RUC y relación.
4. Ejecutar las verificaciones de la tarea, lint, typecheck y regresiones aplicables.
5. Registrar el resultado y actualizar estado solo si todas las verificaciones pasan; no ejecutar migraciones fuera de una base de prueba autorizada.
