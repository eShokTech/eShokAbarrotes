# Fase 7: inventario y movimientos de existencias

## Objetivo
Convertir las existencias del catálogo en inventario operativo, con movimientos trazables y actualización transaccional de cantidades.

## Alcance inicial implementado
- Existencia actual visible por producto y unidad.
- Resumen de productos activos, unidades totales, stock bajo y productos agotados.
- Entradas de mercancía con cantidad positiva y motivo.
- Salidas con validación para impedir existencias negativas.
- Ajustes por conteo físico: la cantidad capturada representa la existencia real contada.
- Historial persistente de movimientos con existencia anterior y posterior.
- Identificación opcional del usuario que registró el movimiento.
- Migración SQLite v9→v10 sin borrar productos ni usuarios.
- Operación offline-first.

## Reglas de inventario
- El stock solo cambia mediante un movimiento registrado.
- Entrada suma unidades; salida resta unidades; ajuste establece la cantidad real contada.
- Cantidades deben ser enteros positivos para entradas/salidas y para el valor contado del ajuste. Los productos fraccionables se habilitarán según la precisión regional en una iteración posterior.
- Ninguna salida puede dejar existencia negativa.
- Cada movimiento guarda tipo, cantidad capturada, existencia anterior, existencia nueva, motivo, usuario y fecha UTC.
- Actualización de producto e inserción de movimiento ocurren en una sola transacción.
- Archivar un producto no elimina su historial ni permite registrar movimientos nuevos.

## Siguiente trabajo dentro de la Fase 7
- Pantalla de historial filtrable por producto, tipo y rango de fechas.
- Conteo físico por lote y revisión de diferencias.
- Alertas configurables de mínimo y agotados.
- Validar y conectar la deducción automática al flujo de ventas cuando Fase 9 se implemente.
- Pruebas de migración real desde una base v9 con datos previos.
- Validación física en dispositivo.

## Criterios de cierre
1. Entradas, salidas y ajustes actualizan la existencia correcta.
2. Las operaciones críticas son transaccionales y tienen historial.
3. Se impide cualquier existencia negativa.
4. Migración conserva los datos existentes.
5. Pruebas de repositorio, análisis estricto y compilación Android verdes.
6. Flujo probado en dispositivo con datos reales de prueba.
