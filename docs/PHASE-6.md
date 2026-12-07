# Fase 6: catálogo de productos

## Objetivo
Crear el catálogo maestro de productos local y confiable que utilizarán inventario y punto de venta. Esta fase registra la identidad comercial del producto y sus precios, sin implementar todavía entradas, salidas ni ajustes de existencias.

## Alcance implementado
- Alta, consulta, edición y archivo/reactivación de productos.
- Nombre, categoría, descripción, código de barras, SKU, unidad, costo, precio de venta y existencia mínima de referencia.
- Búsqueda local por nombre, código de barras, SKU y categoría.
- Códigos de barras y SKU únicos cuando se proporcionan; ambos son opcionales.
- Importes persistidos en centavos enteros.
- Validación de nombre, categoría, unidad, costo, precio y mínimo.
- Archivo lógico: los productos archivados se conservan y pueden consultarse/reactivarse.
- Acceso al catálogo limitado a roles con permiso de administración de inventario.
- Catálogo accesible desde la pestaña Inventario y el acceso rápido Agregar producto.
- Operación totalmente local, sin conexión de red.
- Migración Drift v6→v7 que agrega campos de catálogo conservando productos existentes.

## Fuera de alcance
- Movimientos y conteos de existencias, entradas por compra, ajustes y kardex: Fase 7.
- Escaneo con cámara o lector físico: Fase 13, aunque el código puede capturarse y buscarse manualmente.
- Flujo de venta y carrito: Fase 9.
- Sincronización remota y App Manager real: fases posteriores.

## Pruebas
- Alta y lectura de productos.
- Búsqueda por cada identificador admitido.
- Rechazo de códigos de barras y SKU duplicados.
- Edición y archivo sin borrado físico.
- Conversión de importes a centavos y rechazo de formatos inválidos.
- Migración de base de datos y CI Android completo.

## Criterios de cierre
1. La migración desde esquema 6 conserva todos los productos previos.
2. La app permite crear, editar, buscar y archivar productos offline.
3. Los importes nunca se almacenan en punto flotante.
4. Los identificadores opcionales no se duplican.
5. Los roles sin permiso de inventario no pueden entrar al catálogo.
6. Análisis estricto, pruebas y APK Android CI en verde.
