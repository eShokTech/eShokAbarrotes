# Fase 2: configuración y bootstrap

## Objetivo
Identificar y configurar cada instalación antes de permitir el acceso a las funciones operativas.

## Decisiones de implementación
- Una tienda por instalación.
- UUID independientes para instalación y negocio.
- Configuración persistida en SQLite y disponible sin Internet.
- Moneda inicial MXN; selección inicial también permite USD.
- Datos fiscales opcionales.
- Impuestos desactivados inicialmente para no imponer una regla fiscal no confirmada.
- Tasa de impuesto guardada como puntos base enteros, nunca como double.
- Canal inicial de actualización estable.
- La ausencia de configuración dirige al asistente de primer inicio.

## Entregables
- [x] Tabla local versionada para configuración del negocio.
- [x] Migración de esquema 1 a 2.
- [x] Repositorio de configuración con UUID estables.
- [x] Asistente inicial con nombre comercial, razón social/RFC opcionales, moneda e impuestos.
- [x] Validación de campos y persistencia offline.
- [x] Redirección automática al asistente cuando la instalación aún no está configurada.
- [ ] Pantalla de ajustes para modificar configuración después del primer inicio.
- [ ] Zona horaria, formato numérico y unidades configurables.
- [ ] Registro de auditoría para cambios sensibles.
- [ ] Pruebas de migración desde una base real de versión 1 y restauración.

## Criterios de aceptación
1. Una instalación nueva abre el asistente antes de mostrar las secciones operativas.
2. El nombre comercial es obligatorio; razón social y RFC son opcionales.
3. Moneda e impuestos se guardan localmente sin red.
4. IDs de instalación y negocio se generan una sola vez y permanecen estables al editar.
5. Migrar de esquema 1 a 2 conserva productos, ventas y partidas.
6. Tras completar el asistente, la app abre Inicio y continúa haciéndolo después de reiniciar.
7. Análisis estricto, pruebas y APK Android pasan.

## Estado
Implementación inicial en curso. Los entregables marcados se consideran sujetos a validación del CI; la fase no se cierra hasta probar migración desde una base v1 existente, edición posterior y persistencia tras reinicio del proceso.
