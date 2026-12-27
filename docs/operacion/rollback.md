# Rollback de aplicación y migraciones

## Cuándo detener una publicación

Detenga el despliegue si falla healthcheck, aparecen errores sostenidos de autenticación/autorización, se pierde aislamiento por empresa/RUC, se alteran saldos o conciliaciones, o una migración no termina según lo esperado. No intente corregir un incidente financiero con SQL manual.

## Aplicación

1. Registre commit candidato, hora UTC, entorno, migraciones y síntoma observable sin copiar secretos.
2. Quite tráfico al candidato mediante el mecanismo de despliegue del entorno y vuelva al último artefacto de aplicación conocido como bueno.
3. Compruebe `/api/health`, inicio de sesión, autorización por rol y una lectura de reportes de prueba.
4. Si la aplicación anterior no es compatible con el esquema actual, mantenga el entorno detenido/aislado y escale al responsable de base. No revierta esquema a ciegas.

## Base de datos

Las migraciones se consideran hacia adelante. No borre migraciones ni aplique `db:reset` en entornos compartidos o con información que se deba conservar. Antes de cambiar esquema, conserve respaldo verificado y revise dependencias con el artefacto de aplicación anterior. Para corregir una migración, prepare una nueva migración compensatoria, pruebe primero en Supabase local ficticio, compare integridad y obtenga autorización específica para el destino.

## Cierre del incidente

Reconcile asientos, saldos y reportes afectados; revise auditoría e idempotencia; documente ventana, impacto, mitigación y evidencia. La vuelta de la aplicación no prueba por sí sola la integridad de datos. Producción y cualquier escritura directa requieren autorización explícita y separada.
