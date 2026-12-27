# Respaldo y restauración en entorno de prueba

## Alcance y seguridad

Este procedimiento es solo para Supabase local aislado con datos ficticios. No se ha ejecutado una restauración de aceptación durante esta entrega. No use un proyecto Supabase real ni datos de clientes. La restauración puede sobrescribir datos del destino y requiere autorización específica antes de ejecutarse.

## Preparar respaldo

1. Identifique explícitamente el proyecto Supabase local y registre fecha UTC, versión del commit y migraciones aplicadas.
2. Cree una carpeta de respaldo fuera de Git con permisos locales restringidos.
3. Exporte el esquema y datos de PostgreSQL usando la CLI Supabase instalada y fijada por el proyecto. Incluya roles solo si el entorno de prueba los necesita; nunca exporte secretos del proyecto.
4. Exporte los objetos de Storage privados de prueba por separado. Conserve su ruta/clave, tamaño y SHA-256 en un manifiesto sin contenido sensible.
5. Calcule SHA-256 del archivo de base y del manifiesto. Guarde sumas, hora y versión en el registro de ejercicio.

Los nombres de comando de exportación/restauración de Supabase dependen de la versión de CLI. Confirme `supabase --help`, `supabase db dump --help` y `supabase db reset --help` en el entorno local antes del ejercicio; no improvise flags ni apunte a un proyecto remoto.

## Restaurar y conciliar

1. Use un entorno local limpio e independiente, confirme puertos/URL local y que no haya sesiones de aplicación apuntando a otro proyecto.
2. Verifique SHA-256 del respaldo antes de importarlo.
3. Restaure PostgreSQL y objetos de Storage con comandos compatibles con la CLI instalada. No use `db:reset` en una instancia que contenga datos que deban conservarse.
4. Compruebe que el conteo de filas por tabla acordada coincide con el manifiesto y que las claves foráneas no tienen huérfanos.
5. Compare conteo, tamaño y SHA-256 de objetos de Storage; abra un archivo ficticio de cada tipo esperado mediante la aplicación y confirme que continúa privado.
6. En el fixture del ejercicio, concilie débitos=créditos; en un entorno de ensayo del producto, concilie también asignaciones aprobadas ≤ objetivo de oportunidad y reportes contra sus fuentes.
7. Ejecute lint, typecheck, unitarias, pgTAP y E2E; registre duración, commit, versión de CLI, resultados y diferencias.
8. Si hay discrepancias, detenga el ejercicio, preserve logs redactados y restaure otra vez en un destino desechable.

## Criterios de aceptación

El ejercicio local desechable verifica SHA-256 de un objeto privado y una restauración PostgreSQL con conciliación ficticia de débitos/créditos. Aún no representa una restauración de datos de producto ni certifica conciliaciones financieras reales. Capture evidencia sin datos personales ni credenciales.
