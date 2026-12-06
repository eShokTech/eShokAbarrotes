# Fase 1: fundación técnica

## Alcance aprobado
- Aplicación individual por instalación.
- Flutter para Android e iOS.
- Operación local sin conexión.
- SQLite como persistencia.
- Arquitectura preparada para sincronización futura, sin implementar sincronización ahora.

## Entregables
- [x] Decisiones iniciales documentadas.
- [x] Arquitectura por capas y límites de módulos.
- [x] Entidades principales y reglas de integridad documentadas.
- [x] Flujo transaccional de venta definido.
- [x] Estrategia offline-first y puntos de extensión para sincronización.
- [x] Scaffold Flutter inicial.
- [x] Dependencias y análisis estático configurados.
- [x] Esquema SQLite inicial con creación explícita del esquema.
- [x] Pruebas de creación, persistencia tras cierre/reapertura y rollback transaccional.
- [x] Tema visual extraído a módulo independiente.
- [x] Navegación declarativa con rutas separadas para Inicio, Caja e Inventario.
- [x] Pantalla de error de navegación en español.
- [x] Prueba de navegación entre las tres secciones.
- [ ] Estados globales de error y registro técnico sin datos personales.
- [ ] Componentes reutilizables y layouts adaptables a teléfono/tableta.
- [ ] Accesibilidad básica y revisión final de textos en español.

## Criterios de aceptación
1. El proyecto compila para Android.
2. El proyecto queda preparado para iOS; la compilación iOS está temporalmente diferida por decisión documentada en el plan maestro.
3. La base de datos se crea localmente y sobrevive al cierre/reapertura.
4. La estrategia de migración está versionada y probada.
5. dart analyze --fatal-infos --fatal-warnings pasa.
6. flutter test pasa.
7. Ninguna función base requiere Internet para operar.

## Estado
La fase documental y el scaffold inicial están completados. La implementación de la fundación continúa abierta hasta completar los entregables pendientes y demostrar todos los criterios aplicables en CI Android.

## Regla funcional aprobada por el negocio
- Venta normal: si un producto escaneado tiene existencia cero, mostrar "Producto sin existencia" y no agregarlo al carrito. No se permite inventario negativo.
- Venta común: flujo independiente para cobrar conceptos no inventariables mediante descripción, cantidad y precio. Registra venta y caja, pero no crea productos ni mueve inventario.
