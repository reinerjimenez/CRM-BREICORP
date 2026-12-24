# CRM Breicorp — Dirección visual y experiencia de usuario

Estado: propuesta de diseño derivada de la dirección visual aprobada (moderna, profesional, minimalista, corporativa y adaptable a todos los dispositivos). El sistema visual definitivo se incorporará al blueprint antes de implementar.

## Sistema visual propuesto

La interfaz utilizará una estructura sobria y funcional. UI UX Pro Max recomienda minimalismo para aplicaciones empresariales, jerarquía tipográfica clara, contraste y densidad moderada. La consulta de diseño recomendó colores corporativos neutros y tipografías accesibles; se propone adaptar el acento a la identidad naranja de Breicorp observada en su material de créditos hipotecarios.

| Elemento | Propuesta |
| --- | --- |
| Fondo | #F8F9FA |
| Superficies de formularios, tablas y reportes | #FFFFFF |
| Texto principal y navegación | #171717 |
| Texto secundario | #475569 |
| Bordes | #E2E8F0 |
| Acción principal | #C2410C, texto #FFFFFF |
| Éxito | #166534 |
| Advertencia | #92400E |
| Error | #B91C1C |
| Tipografía | Source Sans 3 para interfaz, Lexend para títulos; cifras tabulares en los importes. |
| Espaciado | Escala de 4, 8, 12, 16, 24 y 32 px. |
| Componentes | Botones, campos, tablas, filtros y diálogos consistentes, iconos SVG con etiquetas accesibles cuando corresponda. |

Utilizar estados semánticos con texto e icono además del color. El contraste de texto, foco visible, operación por teclado, tamaño táctil y navegación con lector de pantalla se verificarán en las vistas implementadas.

## Navegación interna

- Inicio con indicadores gerenciales según autorización y empresa seleccionada.
- Clientes y prospectos, oportunidades, actividades y marketing.
- SaaS, desarrollo digital y servicios profesionales.
- Capital, expedientes, simulador, inversionistas, asesores y cobranzas.
- Finanzas, presupuesto, caja, bancos, reportes y conciliaciones.
- Administración, áreas, usuarios, roles, tarifarios y auditoría, según permisos.

El selector de empresa y los accesos visibles responderán a los permisos. Para el propietario se habilitarán vistas de empresa individual y consolidada.

## Portales externos

| Perfil | Navegación propuesta |
| --- | --- |
| Solicitante/prestatario de Capital | Mi solicitud, inmueble, documentos, estado, contratos, cronograma y pagos. |
| Inversionista de Capital | Inicio, mis inversiones, propuestas autorizadas, pagos, contratos, cronogramas y documentos. |
| Asesor autorizado | Área de colaborador con prospectos asignados, créditos asociados y comisiones. |

Los documentos y estados tendrán un lenguaje claro, mostrando las condiciones que correspondan al participante. La última referencia visual del propietario sugiere un portal Capital con superficies oscuras, acento naranja, panel de inversión y navegación móvil inferior. Se propone emplear esa dirección como inspiración para el portal, con contraste accesible, cifras reales y separación entre resultados históricos y previsiones. El alcance y diseño de las oportunidades dependerán de la revisión de [11-portal-hipotecario.md](11-portal-hipotecario.md). El CRM interno mantiene su propuesta visual corporativa.

## Adaptación de pantallas

| Dispositivo | Comportamiento |
| --- | --- |
| Teléfono | Menú colapsable, formularios en una columna, resúmenes y acciones esenciales al alcance; tablas con vistas compactas accesibles o desplazamiento delimitado si se requieren comparaciones. |
| Tablet | Menú adaptable, paneles y formularios de una o dos columnas de acuerdo con el contenido. |
| Escritorio | Navegación lateral, tablas densas legibles, filtros persistentes y paneles de trabajo con información contextual. |

Las comprobaciones incluirán anchos de 375, 768, 1024 y 1440 px. Cada pantalla deberá mantener navegación por teclado, lectura de importes, estados de carga y errores, mensajes de validación y confirmaciones de acciones críticas.

Las microinteracciones seguirán la metodología de Emil Design Engineering: transiciones discretas, prioritariamente de opacidad y transformación entre 150 y 250 ms, sin retraso artificial para operaciones frecuentes, respetando preferencias de movimiento reducido. Se utilizarán animaciones solo cuando indiquen estado, continuidad o retroalimentación.
