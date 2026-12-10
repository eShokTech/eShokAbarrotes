# Plan maestro de desarrollo de eShokAbarrotes

**Documento rector del proyecto.** Define alcance, orden y criterios obligatorios de aceptación. Ninguna fase posterior puede saltarse una fase bloqueante sin una decisión documentada aquí.

## Estado del proyecto
- Repositorio: https://github.com/eShokTech/eShokAbarrotes
- Plataformas: Android e iOS; ciclo de validación actual centrado en Android.
- Modelo: una tienda por instalación.
- Operación: local, offline-first.
- Idioma: español.
- Moneda inicial: MXN, configurable.
- Estado: Fases 2 y 3 implementadas; Fase 4 de identidad local en validación Android.
- Fecha de reorganización: 2026-12-06.

## Reglas no negociables
1. No permitir inventario negativo en venta normal.
2. Venta común no crea productos ni mueve inventario.
3. Dinero en centavos enteros, no double.
4. Toda operación crítica debe ser transaccional.
5. Operación local sin Internet; la conexión solo se requiere para comprobar/descargar actualizaciones y futuras funciones remotas.
6. No incluir secretos maestros ni contraseñas universales.
7. Todos los textos visibles en español.
8. No cerrar fases sin CI verde y evidencia reproducible.
9. Migraciones deben conservar datos existentes.
10. Cada APK que se distribuya para pruebas debe conservar applicationId y certificado de firma para permitir actualizar sobre la instalación anterior.
11. La instalación de actualizaciones Android siempre pasa por el instalador del sistema y requiere autorización del usuario; no prometer instalación silenciosa.
12. No entregar una actualización si su versión, hash, firma, compatibilidad o canal no han sido validados.

## Orden actualizado de fases
- **Fase 0:** auditoría y estabilización.
- **Fase 1:** fundación técnica, arquitectura, navegación, accesibilidad, errores y pruebas.
- **Fase 2:** configuración y bootstrap del negocio. **Completada.**
- **Fase 3:** centro de actualizaciones Android desde GitHub Releases. Se adelanta para poder instalar y probar cada entrega desde la propia app.
- **Fase 4:** usuarios, roles, PIN y biometría local. Acceso con contraseña retirado por decisión de producto.
- **Fase 5:** contratos desacoplados para eShok App Manager. Implementación aprobada por CI #45; conexión remota real queda para Fase 15.
- **Fase 6:** catálogo de productos y experiencia móvil. Código y CI validados; pendiente aceptación física de fluidez y actualización en dispositivo.
- **Fase 7:** inventario. Implementación funcional incorporada; cierre sujeto a CI Android verde y validación física.
- **Fase 8:** proveedores opcionales y análisis de inventario. Alcance detallado en `docs/PHASE-8.md`; sin compras ni stock máximo.
- **Fase 9:** POS.
- **Fase 10:** caja y pagos.
- **Fase 11:** clientes.
- **Fase 12:** reportes.
- **Fase 13:** periféricos.
- **Fase 14:** respaldos y endurecimiento.
- **Fase 15:** App Manager real y distribución.
- **Fase 16:** sincronización futura.

## Fase 2: configuración y bootstrap
- Configuración tipada y persistente en SQLite.
- UUID de instalación y del negocio.
- Asistente inicial que se muestra antes de las pantallas operativas.
- Nombre comercial obligatorio; razón social y RFC opcionales.
- Moneda configurable, MXN inicial.
- Impuestos opcionales y desactivados por defecto; tasa almacenada en puntos base enteros.
- Zona horaria, formato numérico, unidades y canal de actualización.
- Estado futuro de vinculación con App Manager.
- Auditoría de cambios y restablecimiento seguro.

### Criterios de aceptación
- Instalación nueva abre el asistente.
- Configuración sobrevive a cierre/reinicio.
- Edición posterior no cambia los UUID.
- Migración de esquema preserva datos de versión anterior.
- Todo funciona offline.
- CI Android verde, incluyendo análisis estricto, pruebas y APK.

## Fase 3: centro de actualizaciones Android
El objetivo es que el usuario pueda consultar, descargar y solicitar la instalación de nuevas versiones desde la propia aplicación, sin buscar manualmente cada APK en GitHub.

### Alcance obligatorio
- Consultar GitHub Releases según el canal guardado en configuración: estable, beta o desarrollo.
- Manifiesto de actualización versionado con versión, versionCode, canal, URL del APK, SHA-256, notas de versión y requisitos mínimos.
- Comparación segura de versión instalada contra versión disponible; impedir downgrade salvo flujo explícito de recuperación.
- Descargar APK con progreso, reintento y manejo de falta de espacio/red.
- Verificar SHA-256 antes de abrir el instalador.
- Abrir el instalador oficial de Android mediante URI de contenido segura (FileProvider) y permiso de lectura temporal.
- Explicar al usuario la autorización de instalación desde esta fuente cuando Android la solicite. Nunca intentar instalar silenciosamente.
- Mostrar versión instalada, versión nueva, canal, notas y resultado.
- La app sigue funcionando offline si no se consulta o descarga una actualización.
- Si GitHub no está disponible, conservar la versión instalada y mostrar un mensaje claro.
- Mantener el mismo applicationId y certificado de firma entre APKs de prueba para que Android permita actualizar sin desinstalar ni perder datos.
- Pipeline reproducible para producir artefactos compatibles con actualización. No usar la clave debug efímera de cada runner.
- La publicación de un release debe ser deliberada y separada del CI de cada commit; los artefactos de CI no se deben confundir con releases públicas.

### Seguridad y límites de plataforma
- El hash detecta corrupción, pero no sustituye la firma del APK ni la validación de identidad del publicador.
- Android valida la firma del paquete al instalar. Una actualización debe estar firmada con el mismo certificado que la app ya instalada.
- Las claves privadas de firma no se guardan en el repositorio. Se almacenan en secretos protegidos del pipeline o en un proceso de firma seguro.
- El usuario confirma la instalación con el instalador de Android.
- Esta fase cubre Android. iOS utilizará TestFlight/App Store Connect o mecanismos oficiales de Apple; una app iOS normal no puede auto-instalar IPA arbitrarios desde GitHub.

### Criterios de aceptación
1. La app instalada consulta el canal correcto y muestra versiones disponibles.
2. Un manifiesto inválido, hash incorrecto, canal incompatible o versión inferior se rechaza sin abrir el instalador.
3. La descarga puede cancelarse y reanudarse o repetirse sin corromper la app instalada.
4. Una APK nueva, firmada con la misma clave y con versionCode superior, se instala encima de la anterior conservando datos locales.
5. La app no solicita permisos de instalación hasta que el usuario decide instalar.
6. Los errores de red, GitHub, almacenamiento y permisos se presentan en español y no bloquean el uso normal.
7. Pruebas unitarias para parser/manifiesto, comparación de versiones, hash, canal y errores.
8. Prueba Android de integración para FileProvider/intent e instalación sobre versión previa, documentando cualquier paso manual del instalador.
9. CI Android verde y artefacto instalable descargable.

## Bitácora
- 2026-12-06: CI iOS temporalmente diferido para concentrar validación en Android; el objetivo multiplataforma no se elimina.
- 2026-12-06: iniciado bootstrap Fase 2 con tabla de configuración, migración Drift v1→v2, repositorio UUID y asistente de primer inicio.
- 2026-12-06: añadido esquema 3 con preferencias regionales y tabla de auditoría; pantalla de ajustes permite editar sin regenerar UUID.
- 2026-12-06: esquema 4 agrega canal de actualizaciones y estado de vinculación local con App Manager; se implementa restablecimiento seguro sin borrar datos operativos ni IDs, se valida configuración en repositorio y se corrige migración desde esquema 1.
- 2026-12-06: Fase 2 validada en Android CI #28: generación Drift, formato, análisis estricto, pruebas, compilación APK y publicación de artefacto exitosos.
- 2026-12-06: reordenadas las antiguas fases 5, 3 y 4 a las nuevas fases 3, 4 y 5 respectivamente. Se adelanta el actualizador Android para permitir pruebas de instalación y actualización continua antes de desarrollar autenticación y App Manager.

## Fase 4: usuarios, roles y autenticación local

- Usuarios locales con contraseña y PIN, almacenamiento mediante PBKDF2-HMAC-SHA256 y salt individual.
- Roles iniciales: propietario, administrador, cajero, inventario y consulta.
- Bloqueo temporal después de cinco intentos incorrectos.
- Biometría delegada al sistema operativo; no se almacenan datos biométricos.
- Migración SQLite v4→v5 para usuarios y auditoría.
- La fase requiere pruebas en dispositivo físico antes de considerarse cerrada.

- 2026-12-07: iniciado desarrollo de Fase 4 de identidad local; el actualizador Android de Fase 3 produjo APK de desarrollo #38.

- 2026-12-07: CI #42 aprobó análisis, pruebas y APK de desarrollo. Inicia Fase 5 con protocolo versionado de App Manager y ajustes acordados de acceso: PIN/biometría, selector de usuarios y biometría exclusiva de Administrador.

- 2026-12-07: corrección de elegibilidad biométrica: la cuenta Propietario creada en el primer inicio es la cuenta principal y recibe privilegios biométricos equivalentes al Administrador; los demás roles permanecen excluidos. CI #45 aprobó la corrección previa de análisis estricto.
- 2026-12-07: iniciada Fase 6. Esquema local v7 incorpora categoría, descripción, costo, unidad y existencia mínima; se construye catálogo offline con alta, edición, búsqueda y archivo lógico.

## Fase 6 ampliada: catálogo, experiencia móvil y herramientas de tienda

Esta fase conserva el catálogo offline ya iniciado y añade una capa transversal obligatoria de fluidez y navegación móvil.

### Alcance
- Optimizar el arranque y el selector de usuarios. Las comprobaciones de configuración inicial se consultan una sola vez y se invalidan cuando cambia el estado del asistente.
- Ejecutar el cálculo de hashes PIN fuera del isolate de interfaz para evitar bloqueos durante autenticación y creación de usuarios.
- Formularios de alta y edición como pantallas integradas en la navegación, no como diálogos flotantes.
- Botón visible para regresar, botón Atrás de Android y gestos del sistema sin cerrar accidentalmente la aplicación.
- Alta y edición de productos dentro de la interfaz.
- Escáner con cámara para EAN-13, EAN-8, UPC-A, UPC-E, Code 128, Code 39, Code 93, ITF, Codabar y QR.
- Consulta offline de producto por código de barras.
- Checador de precios con escaneo y captura manual; muestra nombre, categoría, unidad y precio vigente.
- Alta rápida de un producto nuevo con el código ya capturado cuando el escaneo no encuentre coincidencia.
- Los formularios conservan validaciones, unicidad de código/SKU y almacenamiento monetario en centavos enteros.

### Reglas de experiencia
- Ningún formulario principal de operación debe depender de un cuadro de diálogo.
- Las pantallas secundarias se integran al shell y muestran un botón de regreso; se ocultan temporalmente las barras de navegación principales para dar espacio al trabajo.
- La cámara se activa únicamente al abrir el escáner y se libera al salir.
- El escaneo no crea ni modifica productos por sí solo: primero consulta el catálogo y solicita una acción explícita.
- El checador solo consulta productos activos y funciona sin Internet.
- No se debe hacer trabajo criptográfico costoso en el hilo de interfaz.
- Cada nueva pantalla debe probarse en tamaño móvil y navegación de regreso.

### Criterios de aceptación
1. El inicio y selector de usuario no ejecutan consultas repetidas de bootstrap en cada redirección.
2. El hash PIN se calcula fuera del isolate de interfaz y conserva compatibilidad con hashes existentes.
3. Alta y edición de producto funcionan como pantallas integradas y regresan al catálogo sin cerrar la app.
4. Alta de usuario y confirmación de PIN biométrico usan pantallas integradas.
5. El escáner detecta los formatos listados, evita procesar dos veces el mismo resultado y libera la cámara al salir.
6. Un código existente abre el producto correspondiente; un código desconocido permite iniciar el alta con el código precargado.
7. El checador consulta por cámara o entrada manual y muestra el precio local correcto.
8. Las pruebas cubren navegación de regreso, alta de producto y consulta de precio.
9. Análisis estricto, pruebas completas, compilación Android y publicación de artefacto deben terminar en verde.

### Nota de compatibilidad del escáner
La revisión del repositorio disponible eShokTech/eShokFixMobile no encontró una implementación de cámara o lector de códigos de barras en sus archivos actuales. Por ello, esta fase implementa el flujo de lectura nativo con mobile_scanner y lo integra al catálogo local; no se atribuyen al otro repositorio comportamientos de escaneo que no están presentes en su código fuente.


## Fase 7: inventario y movimientos de existencias

- Esquema SQLite v10 incorpora movimientos; v11 agrega sesiones/líneas de conteo físico y preferencias de alertas, con migración conservadora.
- Entradas, salidas, ajustes y conteos por lote actualizan stock dentro de transacciones.
- No se permiten existencias negativas; cada cambio conserva cantidad anterior/nueva, motivo, actor y fecha.
- Vista de existencias con resumen, búsqueda, estados de bajo stock y agotados.
- Historial filtrable por producto, tipo y rango de fechas.
- Conteos físicos por lote con captura de todos los productos y aplicación atómica de diferencias.
- Alertas locales configurables para stock bajo y productos agotados.
- La deducción automática por ventas se integra en Fase 9, cuando exista el flujo POS; no se simula antes de tiempo.


## Fase 8: proveedores opcionales y análisis de inventario

- Esquema SQLite v12 agrega proveedores y relación opcional desde productos, con migración v11→v12 conservadora.
- Registro y edición sencilla de proveedores; teléfono y notas opcionales.
- Un producto puede no tener proveedor y se clasifica como Artículo general.
- Reporte filtrable por todos los productos, Artículo general o proveedor.
- El reporte presenta existencias, mínimo, costo, precio de venta, valor del inventario a costo y valor potencial de venta.
- No se incorpora máximo de stock, órdenes de compra, recepción de mercancía ni cuentas por pagar.
- Desactivar un proveedor conserva la relación histórica con sus productos.
- Las métricas de rotación y productos sin movimiento se posponen hasta que Fase 9 registre ventas reales en POS.
- Versión objetivo: 0.1.0.004.
- La fase no se considera cerrada hasta que CI Android esté verde y se valide la migración y el flujo en dispositivo.
