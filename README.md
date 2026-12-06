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
7. Las reglas de calidad, seguridad, actualizaciones y aceptación por fase están definidas en el plan maestro.

## Documento rector
- **[Plan maestro de desarrollo](docs/MASTER-PLAN.md)**: fases, arquitectura, configuración, autenticación, biometría, App Manager, actualizaciones y criterios obligatorios.
- [Arquitectura técnica](docs/ARCHITECTURE.md)
- [Hoja de ruta resumida](docs/ROADMAP.md)
- [Fase 1: fundación](docs/PHASE-1.md)

## Estado
El plan maestro es la referencia oficial para la ejecución. La base de código inicial todavía requiere estabilización y validación antes de construir módulos funcionales. No se marcará ninguna fase como terminada sin cumplir sus criterios de aceptación.
