# Fase 7: inventario y movimientos de existencias

## Objetivo
Convertir las existencias del catálogo en inventario operativo, con movimientos trazables, conteos físicos por lote y alertas configurables, sin depender de Internet.

## Alcance implementado
- Existencia actual por producto y unidad, con búsqueda por nombre, código y SKU.
- Resumen de productos activos, unidades totales, stock bajo y productos agotados.
- Entradas, salidas y ajustes individuales con motivo y actor opcional.
- Historial persistente de movimientos con cantidad anterior, cantidad nueva, motivo, actor y fecha UTC.
- Historial consultable con filtros por producto, tipo de movimiento y rango de fechas.
- Conteos físicos por lote: sesión, productos incluidos, existencia del sistema, captura física y diferencias.
- Aplicación transaccional de todas las diferencias del conteo; cada diferencia crea su movimiento de ajuste y deja la sesión cerrada.
- Preferencias locales para alertas de stock bajo y productos agotados.
- Migración SQLite v10→v11 para crear sesiones/líneas de conteo y preferencias, conservando productos y movimientos.
- Operación offline-first.

## Reglas de inventario
- El stock solo cambia mediante un movimiento registrado.
- Entrada suma unidades; salida resta unidades; ajuste establece la existencia real contada.
- Entradas y salidas requieren cantidades enteras mayores a cero. Un ajuste puede establecer cero.
- Ninguna salida puede dejar existencia negativa.
- Cada movimiento conserva tipo, cantidad capturada, existencia anterior, existencia nueva, motivo, usuario y fecha UTC.
- Actualización de producto e inserción de movimiento ocurren en una sola transacción.
- Un conteo por lote captura la fotografía inicial de productos y existencias al crearse.
- No se puede cerrar un conteo incompleto ni volver a aplicar un conteo cerrado.
- Al cerrar el conteo, las diferencias y movimientos se guardan en una sola transacción. Si una validación falla, no se aplica ningún cambio.
- Archivar un producto no elimina su historial ni permite movimientos manuales nuevos.
- Las alertas son locales y respetan las preferencias de la tienda.

## Fuera de esta fase
- Descuento automático de existencias por venta: se conectará al flujo POS de la Fase 9, con transacción conjunta de venta y movimientos.
- Lotes, caducidades y números de serie no forman parte del conteo por lote de esta fase. Aquí “por lote” significa una sesión de conteo que agrupa todos los productos activos.

## Criterios de aceptación
1. Entradas, salidas y ajustes actualizan la existencia correcta.
2. Las operaciones críticas son transaccionales y tienen historial.
3. Se impide cualquier existencia negativa.
4. El historial filtra por producto, tipo y fechas.
5. El conteo incluye los productos activos al inicio, exige capturar cada uno y aplica las diferencias atómicamente.
6. Un conteo finalizado no puede aplicarse por segunda vez.
7. Las preferencias de alertas sobreviven al reinicio y filtran stock bajo/agotados.
8. Migración real desde esquema v10 conserva productos y movimientos existentes.
9. Pruebas de repositorio, migración, análisis estricto, pruebas completas y compilación Android verdes.
10. Validación física en dispositivo de entradas, salidas, conteo e historial.

## Bitácora
- 2026-12-07: esquema v11 y repositorio de inventario incorporan conteos por lote, historial filtrable y preferencias de alertas.
- 2026-12-07: se agregan pantallas de historial, sesiones de conteo y captura/aplicación de conteos.
