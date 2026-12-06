# Arquitectura técnica

## 1. Objetivo
Construir una aplicación de punto de venta móvil, offline-first y multiplataforma. La primera versión está dirigida a un negocio por instalación; no se implementa multiempresa ni multisucursal todavía.

## 2. Stack
| Capa | Tecnología | Responsabilidad |
|---|---|---|
| Aplicación | Flutter / Dart | Android e iOS desde una sola base de código |
| Interfaz | Material 3 | Componentes táctiles y adaptables |
| Estado | Riverpod | Estado explícito e inyección de dependencias |
| Navegación | go_router | Rutas y protección por sesión/permisos |
| Persistencia | SQLite mediante Drift | Datos locales, consultas tipadas y migraciones |
| Identificadores | UUID | Identidad estable para registros y futura sincronización |
| Pruebas | flutter_test | Dominio, persistencia y widgets |

Las versiones concretas de paquetes se fijarán al crear el proyecto Flutter y se comprobará su compatibilidad con el SDK instalado. No se deben copiar versiones sin validar.

## 3. Arquitectura por capas
- **Presentación:** pantallas, widgets, navegación y controladores de estado. No contiene reglas de negocio.
- **Aplicación:** casos de uso como registrar venta, recibir compra, abrir caja y realizar corte.
- **Dominio:** entidades, objetos de valor, políticas y validaciones independientes de Flutter y SQLite.
- **Datos:** repositorios, tablas Drift, mapeadores, migraciones y adaptadores.

Regla de dependencia: presentación → aplicación → dominio. Datos implementa los contratos definidos hacia el dominio/aplicación. El dominio no importa Flutter, Drift ni servicios externos.

## 4. Módulos y límites
1. **Identidad y configuración:** negocio, moneda, preferencias, usuarios y roles locales.
2. **Catálogo:** productos, categorías, unidades, códigos de barras y precios.
3. **Inventario:** existencias, entradas, salidas, ajustes y movimientos.
4. **Ventas:** carrito, partidas, descuentos autorizados, pagos y cancelaciones.
5. **Caja:** turnos, fondo inicial, entradas, retiros y arqueos.
6. **Compras:** proveedores, documentos de compra y recepción.
7. **Clientes:** datos mínimos e historial.
8. **Reportes:** consultas derivadas de ventas, pagos y movimientos.
9. **Dispositivos:** cámara/lector, impresoras y respaldos.

Los módulos no deben modificar directamente las tablas de otros módulos. Deben usar casos de uso o contratos de repositorio.

## 5. Modelo de datos inicial
Entidades principales:
- BusinessProfile
- User, Role y Permission
- Product, Category, Barcode y Unit
- StockBalance y StockMovement
- Sale, SaleLine, Payment y SaleCancellation
- CashSession y CashMovement
- Supplier, Purchase y PurchaseLine
- Customer
- AppSetting

### Reglas de integridad
- Dinero: enteros en centavos (amount_minor); no usar double para cálculos monetarios.
- Cantidades: decimal de precisión definida por unidad; validar fracciones permitidas.
- Una venta confirmada, sus partidas, pagos y movimientos de inventario se guardan en una sola transacción.
- No borrar ventas confirmadas ni movimientos históricos: cancelar mediante operaciones compensatorias y motivo.
- Cada movimiento de inventario conserva tipo, cantidad, costo cuando corresponda, referencia de origen y fecha.
- SKU y código de barras deben tener reglas de unicidad explícitas.
- Fechas persistidas en UTC; presentación en la zona horaria local.
- Toda tabla mutable incluye UUID y marcas de creación/actualización.

## 6. Offline-first y sincronización futura
La base local es la fuente operativa durante la primera versión. Ninguna venta, consulta de catálogo ni corte debe requerir conexión.

Para no bloquear la futura sincronización:
- UUID generados en el dispositivo, no IDs autoincrementales como identidad pública.
- Registrar cambios de negocio como movimientos/eventos persistidos, no depender de reconstruirlos desde el estado final.
- Preparar metadatos created_at, updated_at, deleted_at (solo para datos maestros donde aplique) y revision.
- Diseñar una futura bandeja de salida transaccional (sync_outbox) para publicar cambios confirmados.
- Operaciones remotas futuras deberán ser idempotentes y llevar identificador de operación.
- No implementar todavía servidor, WebSocket, login remoto, resolución de conflictos ni sincronización automática.

La sincronización futura deberá respetar el modelo de negocio individual y no convertir silenciosamente una instalación en multisucursal.

## 7. Flujo crítico: registrar venta
1. Validar que exista una sesión de caja abierta cuando la política del negocio lo requiera.
2. Cargar precios y reglas vigentes desde la base local.
3. Validar existencias según la configuración del negocio.
4. Calcular subtotal, descuentos, impuestos y total con aritmética decimal/entera exacta.
5. Recibir uno o varios pagos y validar que cubran el total.
6. En una transacción SQLite: guardar venta, partidas, pagos, movimientos de inventario y movimiento de caja.
7. Confirmar transacción y mostrar resultado.
8. La impresión del ticket es posterior y no debe revertir una venta ya confirmada.

Si falla cualquier escritura dentro de la transacción, no debe quedar una venta parcial.

## 8. Seguridad y privacidad
- Datos locales protegidos por los mecanismos disponibles del sistema operativo; evaluar cifrado de base de datos según riesgo y costo de mantenimiento.
- No almacenar números completos de tarjetas ni datos sensibles de pago.
- Bloqueo de funciones administrativas mediante roles/PIN.
- Respaldos con validación de integridad y restauración probada.
- Solicitar permisos de cámara/Bluetooth solo cuando la función se use.

## 9. Estrategia de pruebas
- Unitarias para cálculos, descuentos, impuestos, existencias y reglas de caja.
- Integración para transacciones y migraciones SQLite.
- Widgets para flujos de caja y formularios.
- Pruebas de regresión para cancelaciones, pagos mixtos y fallos durante una venta.
- Pruebas de restauración de respaldos antes de declarar estable una versión.

## 10. Decisiones que requieren validación del cliente
- Si se permite vender con inventario negativo.
- Si habrá impuestos configurables y precios con impuesto incluido.
- Unidades fraccionarias y báscula.
- Métodos de pago requeridos.
- Formato de ticket e impresora objetivo.
- Uso de varios cajeros y permisos.
- Reglas de devolución y cancelación.


## 11. Política de venta e inventario

### Venta normal (con inventario)
- El escaneo/búsqueda de un producto consulta su existencia disponible.
- Si la existencia es mayor que cero, el producto puede agregarse al carrito respetando la cantidad disponible.
- Si la existencia es cero, se informa claramente: "Producto sin existencia" y no se agrega al carrito.
- La validación se repite al confirmar la venta para evitar que dos operaciones locales consuman la misma existencia.
- La venta confirmada descuenta existencias mediante un movimiento de inventario dentro de la misma transacción que registra venta, partidas, pagos y caja.

### Venta común (sin inventario)
- Es un flujo separado del catálogo y del escáner de inventario.
- Permite capturar descripción, cantidad y precio unitario para cobrar un concepto que no está registrado como producto inventariable.
- Puede incluir uno o varios conceptos en el carrito.
- Registra la venta, sus partidas, pagos y movimiento de caja.
- No crea productos, no genera movimientos de inventario y no altera existencias.
- Las partidas se identifican explícitamente como conceptos sin inventario para distinguirlas en reportes.
- La utilidad solo se calcula cuando existe un costo capturado y válido; no se debe asumir que el total cobrado equivale a utilidad.

No se permitirá inventario negativo por la ruta de venta normal. La venta común no es un mecanismo para evadir el control de existencias de productos registrados.
