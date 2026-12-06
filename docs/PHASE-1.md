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
- [x] Pantalla de error de navegación en español, sin exponer detalles técnicos al usuario.
- [x] Registro técnico local de errores sin datos personales.
- [x] Componentes compartidos para limitar ancho y centrar contenido.
- [x] Navegación inferior en teléfono y lateral en pantallas amplias.
- [x] Pruebas de navegación en tamaños de teléfono y tableta.
- [x] Etiquetas semánticas en indicadores y accesos principales.
- [ ] Revisión de accesibilidad con lector de pantalla en dispositivos reales.
- [x] Prueba de ciclo de vida: conserva la sección activa al pasar por inactiva, pausada y reanudada.
- [x] Persistencia local comprobada tras cerrar y reabrir SQLite mediante prueba de integración.
- [ ] Prueba de restauración tras terminación completa del proceso Android.

## Criterios de aceptación
1. El proyecto compila para Android.
2. El proyecto queda preparado para iOS; la compilación iOS está temporalmente diferida por decisión documentada en el plan maestro.
3. La base de datos se crea localmente y sobrevive al cierre/reapertura.
4. La estrategia de migración está versionada y probada.
5. dart analyze --fatal-infos --fatal-warnings pasa.
6. flutter test pasa.
7. La navegación y el contenido se adaptan a teléfono y tableta.
8. Los errores técnicos se registran sin mostrar stack traces al usuario.
9. Ninguna función base requiere Internet para operar.

## Estado
La Fase 1 sigue abierta hasta completar revisión de accesibilidad con lector de pantalla en dispositivos físicos y prueba de restauración tras terminación completa del proceso Android. El CI simula pausa/reanudación y verifica persistencia SQLite tras cierre/reapertura; no demuestra por sí solo restauración del proceso real.

## Regla funcional aprobada por el negocio
- Venta normal: si un producto escaneado tiene existencia cero, mostrar "Producto sin existencia" y no agregarlo al carrito. No se permite inventario negativo.
- Venta común: flujo independiente para cobrar conceptos no inventariables mediante descripción, cantidad y precio. Registra venta y caja, pero no crea productos ni mueve inventario.
