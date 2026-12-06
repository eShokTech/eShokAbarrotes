# Plan maestro de desarrollo de eShokAbarrotes

**Documento rector del proyecto.** Define alcance, orden y criterios obligatorios de aceptación. Ninguna fase posterior puede saltarse una fase bloqueante sin una decisión documentada aquí.

## Estado del proyecto
- Repositorio: https://github.com/eShokTech/eShokAbarrotes
- Plataformas: Android e iOS
- Modelo: una tienda por instalación
- Operación: local, offline-first
- Idioma: español
- Moneda inicial: MXN, configurable
- Estado: ejecución por fases; Android como CI activo
- Fecha: 2026-12-06

## Reglas no negociables
1. No permitir inventario negativo en venta normal.
2. Venta común no crea productos ni mueve inventario.
3. Dinero en centavos enteros, no double.
4. Toda operación crítica debe ser transaccional.
5. Operación local sin Internet.
6. No incluir secretos maestros ni contraseñas universales.
7. Todos los textos visibles en español.
8. No cerrar fases sin CI y evidencia reproducible.
9. Migraciones deben conservar datos existentes.

## Fases
- Fase 0: auditoría y estabilización.
- Fase 1: fundación técnica, arquitectura, navegación, accesibilidad, errores y pruebas.
- Fase 2: configuración y bootstrap del negocio.
- Fase 3: usuarios, roles, PIN, contraseña y biometría.
- Fase 4: contratos desacoplados para eShok App Manager.
- Fase 5: actualizador por GitHub Releases.
- Fase 6: catálogo.
- Fase 7: inventario.
- Fase 8: compras y proveedores.
- Fase 9: POS.
- Fase 10: caja y pagos.
- Fase 11: clientes.
- Fase 12: reportes.
- Fase 13: periféricos.
- Fase 14: respaldos y endurecimiento.
- Fase 15: App Manager real y distribución.
- Fase 16: sincronización futura.

## Fase 2: configuración y bootstrap
- Configuración tipada y persistente en SQLite.
- UUID de instalación y del negocio.
- Asistente inicial que se muestra antes de las pantallas operativas.
- Nombre comercial obligatorio; razón social y RFC opcionales.
- Moneda configurable, MXN inicial.
- Impuestos opcionales y desactivados por defecto; tasa almacenada en puntos base enteros.
- Zona horaria, formato numérico, unidades y canal de actualización.
- Estados futuros de vinculación con App Manager.
- Auditoría de cambios y restablecimiento seguro.

### Criterios
- Instalación nueva abre el asistente.
- Configuración sobrevive a cierre/reinicio.
- Edición posterior no cambia los UUID.
- Migración de esquema preserva datos de versión anterior.
- Todo funciona offline.
- CI Android verde.

## Bitácora
- 2026-12-06: CI iOS temporalmente diferido para concentrar validación en Android; el objetivo multiplataforma no se elimina.
- 2026-12-06: iniciado bootstrap Fase 2 con tabla de configuración, migración Drift v1→v2, repositorio UUID y asistente de primer inicio.
- 2026-12-06: añadido esquema 3 con preferencias regionales y tabla de auditoría; pantalla de ajustes permite editar sin regenerar UUID.

- 2026-12-06: esquema 4 agrega canal de actualizaciones y estado de vinculación local con App Manager; se implementa restablecimiento seguro sin borrar datos operativos ni IDs, se valida configuración en repositorio y se corrige migración desde esquema 1.
