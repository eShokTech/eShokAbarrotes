# Fase 2: configuración y bootstrap

## Objetivo
Identificar y configurar cada instalación antes de permitir el acceso a las funciones operativas.

## Decisiones de implementación
- Una tienda por instalación.
- UUID independientes para instalación y negocio, estables al editar.
- Configuración persistida en SQLite y disponible sin Internet.
- Moneda inicial MXN; selección inicial también permite USD.
- Datos fiscales opcionales.
- Impuestos desactivados inicialmente para no imponer una regla fiscal no confirmada.
- Tasa de impuesto guardada como puntos base enteros, nunca como double.
- Configuración regional inicial es_MX.
- Zona horaria inicial local, configurable para Matamoros/Reynosa, Ciudad de México, Cancún y Tijuana.
- Unidades iniciales pza, kg, g, L, ml y caja; precisión de cantidad configurable.
- Auditoría local de cambios de configuración.
- Canal de actualizaciones seleccionable y persistente.
- Estado local preparado para la futura vinculación con App Manager.

## Entregables
- [x] Tabla local versionada para configuración del negocio.
- [x] Migraciones de esquema y repositorio con UUID estables.
- [x] Asistente inicial con nombre comercial, razón social/RFC opcionales, moneda e impuestos.
- [x] Validación de campos y persistencia offline.
- [x] Redirección automática al asistente cuando la instalación aún no está configurada.
- [x] Pantalla de ajustes para modificar configuración después del primer inicio.
- [x] Zona horaria, formato regional, precisión y unidad predeterminada configurables.
- [x] Registro transaccional de cambios de configuración.
- [x] Canal de actualizaciones seleccionable, persistente y auditado (estable, beta y desarrollo).
- [x] Estado local de vinculación con App Manager preparado, sin simular una conexión remota inexistente.
- [x] Restablecimiento confirmado que conserva productos, ventas, partidas, auditoría e identificadores.
- [x] Validación de datos en el repositorio, además de la interfaz.
- [x] CI Android #28: generación Drift, formato, análisis estricto, pruebas, compilación APK y publicación del artefacto exitosos.

## Criterios de aceptación
1. Una instalación nueva abre el asistente antes de mostrar las secciones operativas.
2. El nombre comercial es obligatorio; razón social y RFC son opcionales.
3. Moneda, impuestos y preferencias regionales se guardan localmente sin red.
4. Editar configuración no cambia los UUID de instalación y negocio.
5. Migraciones preservan productos, ventas, partidas y configuración previa.
6. Cambios sensibles se registran en la misma transacción que actualiza la configuración.
7. Tras completar el asistente, la app abre Inicio y continúa haciéndolo después de reiniciar.
8. Análisis estricto, pruebas y APK Android pasan.

## Estado
**COMPLETADA.** Validada por GitHub Actions Android #28, ejecución exitosa de todos los pasos del pipeline.

### Endurecimiento pendiente para fase 14
- Prueba de migración desde archivo SQLite real de esquema 2.
- Prueba de restauración después de terminar el proceso Android.
