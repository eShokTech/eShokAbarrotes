# Fase 6: catálogo de productos y experiencia móvil

## Objetivo
Completar el catálogo maestro local y la experiencia de captura móvil antes de iniciar movimientos de inventario.

## Alcance
- Alta, consulta, edición, búsqueda, archivo y reactivación de productos offline.
- Datos: nombre, categoría, descripción, código de barras, SKU, unidad, costo, precio y existencia mínima.
- Códigos/SKU únicos cuando se proporcionan; importes almacenados en centavos enteros.
- Escáner de cámara integrado en el campo Código de barras del formulario de alta y edición. La lectura rellena el campo, no guarda el producto automáticamente.
- Checador de precios conserva su lector independiente y captura manual.
- Cámara activa únicamente durante el escaneo y liberada al salir.
- PIN calculado en isolate con compatibilidad con los hashes existentes.
- Consulta de configuración y usuarios del router cacheada para no repetir lecturas de SQLite en cada redirección.

## Fuera de alcance
- Movimientos, conteos, entradas, ajustes y kardex: Fase 7.
- Carrito y flujo de venta: Fase 9.
- App Manager remoto: Fase 15.

## Versionado
- La versión visible utiliza cuatro bloques X.Y.Z.NNN.
- La primera actualización de esta convención será 0.1.0.001.
- La secuencia aumenta únicamente tras una publicación de desarrollo exitosa; un CI fallido no consume número.
- Los tres primeros bloques solo cambian por decisión explícita del responsable del producto.
- Android versionCode es un entero técnico independiente y monotónico.
- pubspec conserva SemVer compatible con Dart; CI inyecta la versión visible con build-name.

## Criterios de cierre
1. El escáner integrado rellena el campo Código de barras.
2. El checador de precios conserva su escáner independiente.
3. Catálogo y validaciones siguen funcionando offline.
4. El manifiesto acepta X.Y.Z.NNN y rechaza otros formatos.
5. El pipeline genera la siguiente secuencia desde el último release de desarrollo publicado.
6. Análisis estricto, pruebas, APK y publicación terminan en verde.
7. Validación física pendiente: escaneo real, actualización sobre instalación previa y percepción de fluidez en el dispositivo objetivo.

## Bitácora
- 2026-12-07: escáner integrado al formulario; se elimina el acceso duplicado del catálogo.
- 2026-12-07: secuencia visible automática basada en la última publicación exitosa.
- 2026-12-07: se cachea la consulta inicial del router para evitar lecturas repetidas durante redirecciones.
