# Verificación del blueprint — Sprint 0

**Resultado: planificación aprobada y verificación técnica aislada superada.**

Verificación de The Architect realizada exclusivamente en una copia temporal, con instalación de paquetes autorizada, Docker y Supabase local en puertos 55321/55322. Los 17 pasos del CRM siguen pendientes de implementación.

| Verificación | Resultado |
| --- | --- |
| Auditoría estructural | 20 secciones, 7 épicas, 17 tareas, 15 sprints. IDs, dependencias, checkpoints, archivos y comandos correspondieron entre los artefactos; cero incidencias detectadas en dichas comprobaciones. |
| Registro de dependencias y lockfile | Pines cotejados en npm. Versiones de paquetes directos coincidentes con el lockfile. |
| Bootstrap repetido | Dos ejecuciones consecutivas correctas. Tras ajustar ESLint se repitió dos veces y la segunda quedó al día. |
| npm run lint; npm run typecheck | Correctos; lint se repitió con el pin definitivo. |
| npm run test:unit -- tests/unit/health.test.ts | 1/1 prueba aprobada. |
| npm run build | Compilación y comprobación TypeScript correctas en la aplicación mínima de prueba. |
| next start y peticiones HTTP | GET /api/health 200 con {"status":"ok"}; POST 405. |
| npm run db:start | Correcto. Supabase PostgreSQL 17 local aplicó la primera migración. |
| npm run db:env | Correcto. Variables locales escritas sin exponer claves. |
| npm run db:reset | Correcto, exclusivamente base ficticia local. Migración reaplicada y seed ejecutado. |
| npm run test:db | PASS, 7/7 pruebas: tablas, RLS, FK y ausencia de lectura anónima en ambas tablas. |

Incidencias resueltas: los plugins ESLint de Next declaraban compatibilidad hasta la línea 9; se comprobó y fijó ESLint 9.39.5, se regeneró el lockfile y lint pasó. Esta línea está marcada como sin soporte por npm; revisar primero en Sprint 1 si existe un conjunto compatible y mantenido o una alternativa actual. La primera ejecución de pgTAP detectó dos aserciones mal formadas. Se corrigieron mediante la firma de tres argumentos de has_table(schema, table, description) y se agregaron dos pruebas de acceso anónimo: 7/7 aprobadas. La CLI avisó que --local de db reset será retirado en la próxima versión mayor; el pin actual lo admite y la restricción de usar solo una instancia local queda explícita.

El código mínimo y migración utilizados para comprobar la viabilidad se ejecutaron fuera del proyecto real. El paquete workspace contiene únicamente configuraciones y material de bootstrap. La verificación todavía no constituye la aceptación de negocio, la carga, seguridad integral ni cumplimiento fiscal/regulatorio: esos resultados pertenecen a los sprints de ejecución y controles de lanzamiento previstos.
