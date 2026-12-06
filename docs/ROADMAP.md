# Hoja de ruta

## Fase 1. Fundación técnica
- Definir arquitectura, módulos, reglas de dominio y modelo inicial.
- Crear proyecto Flutter multiplataforma.
- Configurar análisis estático, formato y pruebas.
- Implementar persistencia local y migración inicial.
- Validar compilación Android e iOS donde el entorno lo permita.

**Criterio de salida:** proyecto reproducible, base local inicializada, arquitectura documentada y pruebas automatizadas pasando.

## Fase 2. Catálogo e inventario
- Alta, edición, búsqueda y archivo de productos.
- Categorías, unidades y códigos de barras.
- Existencias y movimientos de inventario.
- Importación/exportación básica y validaciones.

## Fase 3. Caja y ventas
- Apertura de caja.
- Búsqueda/escaneo y carrito.
- Pagos, cambio y ticket.
- Venta atómica con actualización de inventario y caja.
- Cancelación compensatoria con permisos y motivo.

## Fase 4. Compras y administración
- Proveedores y compras.
- Recepción de mercancía.
- Clientes.
- Usuarios, roles y permisos.
- Caducidades y alertas.

## Fase 5. Reportes y periféricos
- Cortes, arqueos y reportes.
- Impresión térmica Bluetooth.
- Escaneo con cámara.
- Respaldos y restauración.

## Fase 6. Preparación comercial
- Instalador y distribución Android/iOS.
- Onboarding y configuración del negocio.
- Licenciamiento integrado con eShok App Manager, sujeto a definición de producto.
- Telemetría mínima opcional y diagnóstico sin exponer datos comerciales.

## Fase futura. Sincronización
- Diseñar el servicio y protocolo cuando exista una necesidad real validada.
- Sincronización autenticada, idempotente y reintentable.
- Backups, resolución explícita de conflictos y observabilidad.
- No forma parte del alcance inicial.

## Reglas de trabajo
- Cada fase debe cerrar con pruebas, revisión de regresiones y evidencia de compilación.
- No declarar una función terminada solo porque la pantalla exista.
- No mezclar funcionalidades futuras con la fase activa.
- Mantener los textos visibles de la aplicación en español.


## Regla transversal de ventas e inventario
La venta normal nunca permite vender un producto inventariable con existencia cero; debe mostrar "Producto sin existencia". La venta común es un flujo separado para conceptos sin inventario, con descripción, cantidad y precio, que registra ingresos y caja sin crear productos ni modificar existencias.
