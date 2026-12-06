# eShokAbarrotes

Sistema móvil de punto de venta y administración para tiendas de abarrotes, inspirado en la rapidez operativa de Eleventa y diseñado para teléfonos y tabletas.

## Decisiones iniciales
- **Modelo comercial:** individual. Cada instalación administra un negocio.
- **Plataformas:** Flutter para Android e iOS.
- **Operación:** local y sin conexión como principio de diseño.
- **Sincronización:** no se implementa en la primera etapa; la arquitectura queda preparada para incorporarla posteriormente.
- **Persistencia:** SQLite local.
- **Idioma y formato inicial:** español, moneda configurable con MXN como valor inicial.

## Principios del producto
1. La venta debe poder completarse con pocos toques.
2. La operación de caja no puede depender de Internet.
3. Los movimientos de inventario y caja deben quedar registrados y ser auditables.
4. Los importes se almacenan en unidades monetarias enteras (centavos), nunca en coma flotante.
5. Los identificadores serán UUID y los registros tendrán fechas consistentes para facilitar una futura sincronización.
6. La interfaz será táctil, clara y adaptable a teléfonos y tabletas.

## Alcance funcional previsto
- Punto de venta y carrito.
- Catálogo, categorías, códigos de barras y existencias.
- Compras y entradas de mercancía.
- Proveedores y clientes.
- Caja, turnos, movimientos y cortes.
- Reportes de ventas, costos y utilidad.
- Caducidades y productos por unidad o peso.
- Impresión de tickets y respaldos.

## Documentación
- [Arquitectura técnica](docs/ARCHITECTURE.md)
- [Plan de fases](docs/ROADMAP.md)
- [Fase 1: fundación](docs/PHASE-1.md)

## Estado
Fase 1: definición de arquitectura y contratos de dominio. El repositorio inicia sin código heredado. La implementación de pantallas y módulos funcionales se realizará sobre esta base, validando cada fase con pruebas.
