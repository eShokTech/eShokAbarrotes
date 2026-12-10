# Fase 8: proveedores y análisis de inventario

**Versión objetivo:** 0.1.0.004  
**Estado:** Implementación en CI; pendiente validación Android.

## Objetivo

Organizar el catálogo por proveedor cuando la tienda lo necesite y ofrecer una lectura clara del inventario actual. El registro de proveedores es opcional: la operación de la tienda no depende de usarlo.

## Alcance

- Registro, edición y activación/desactivación de proveedores.
- Nombre obligatorio; teléfono y notas opcionales.
- Asignación opcional de proveedor al crear o editar un producto.
- Los productos sin proveedor se identifican como **Artículo general**.
- Reporte de inventario con filtros para todos los productos, Artículo general o un proveedor.
- Resumen de productos, unidades, stock bajo y agotados.
- Valor actual del inventario a costo y valor potencial a precio de venta.
- Detalle por producto con existencia actual, existencia mínima, costo y precio de venta.
- Migración Drift v11→v12 conservando productos y movimientos existentes.
- Operación local y offline-first.

## Reglas expresas

- No existe existencia máxima ni campo de stock máximo.
- No se agregan órdenes de compra, recepción de mercancía, compras pendientes ni cuentas por pagar.
- El proveedor es una referencia de clasificación, no un flujo de compras.
- Desactivar un proveedor no elimina ni desvincula sus productos existentes.
- Las alertas de stock bajo y agotado siguen dependiendo únicamente de la existencia mínima ya configurada.
- No se inventan métricas de rotación o falta de movimiento. Esas métricas requieren ventas reales y se habilitarán cuando Fase 9 implemente el POS.

## Criterios de aceptación

1. Se puede usar el inventario completo sin registrar proveedores.
2. Se puede crear, editar y desactivar un proveedor.
3. Se puede asignar o retirar un proveedor de un producto.
4. Los productos sin proveedor aparecen bajo Artículo general.
5. El reporte filtra correctamente todos, Artículo general y cada proveedor.
6. Los totales a costo y precio de venta se calculan con centavos enteros y existencias actuales.
7. Los estados de bajo stock y agotado usan el mínimo existente, sin máximo.
8. La migración conserva productos, stock y movimientos previos.
9. Análisis estricto, pruebas, generación Drift y compilación Android terminan en verde.
