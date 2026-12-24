---
paths:
  - "src/modules/finance/**"
  - "src/modules/accounting/**"
  - "src/modules/capital/**"
  - "supabase/migrations/**"
---

# Reglas de datos monetarios

Usa unidades menores o decimal exacto según el contrato del dominio. Confirma operaciones y sus asignaciones en una transacción con clave de idempotencia. Registra auditoría y correcciones por reverso. Distingue fondos de terceros, ingresos propios, obligaciones, adelantos y principal intermediado. Nunca utilices un tarifario real predeterminado ni alteres contratos históricos al cambiar una regla.
