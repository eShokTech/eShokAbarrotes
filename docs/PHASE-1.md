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
- [x] Entidades principales y reglas de integridad.
- [x] Flujo transaccional de venta definido.
- [x] Estrategia offline-first y puntos de extensión para sincronización.
- [ ] Crear scaffold Flutter.
- [ ] Configurar dependencias y análisis estático.
- [ ] Crear esquema SQLite y primera migración.
- [ ] Añadir pruebas iniciales y validar builds.

## Criterios de aceptación
1. El proyecto compila para Android.
2. El proyecto está preparado para iOS y compila en macOS con Xcode.
3. La base de datos se crea localmente y sobrevive al reinicio de la app.
4. Migraciones versionadas y probadas.
5. flutter analyze sin errores.
6. flutter test pasa.
7. Ninguna pantalla o caso de uso requiere Internet para operar en esta fase.

## Nota de estado
La fase documental está completada. La fase de implementación todavía no está completada: el repositorio comenzó vacío y aún falta generar y validar el proyecto Flutter. No se marcará la fase como terminada hasta cumplir los criterios de aceptación.


## Regla funcional aprobada por el negocio
- Venta normal: si un producto escaneado tiene existencia cero, mostrar "Producto sin existencia" y no agregarlo al carrito. No se permite inventario negativo.
- Venta común: flujo independiente para cobrar conceptos no inventariables mediante descripción, cantidad y precio. Registra venta y caja, pero no crea productos ni mueve inventario.
