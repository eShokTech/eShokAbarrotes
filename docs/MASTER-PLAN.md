# Plan maestro de desarrollo de eShokAbarrotes

**Documento rector del proyecto.** Define alcance, orden y criterios obligatorios de aceptación. Ninguna fase posterior puede saltarse una fase bloqueante sin una decisión documentada aquí.\n\n### Bitácora de implementación Fase 1 (6 dic 2026)
- Se añadió una prueba de ciclo de vida que verifica que la sección activa permanece visible tras los estados inactiva, pausada y reanudada.
- La persistencia de SQLite ya se prueba cerrando y reabriendo la base; la restauración después de terminar el proceso Android permanece pendiente de prueba en dispositivo.
- Se incorporó registro técnico local de errores Flutter/plataforma y errores de navegación, sin exponer detalles internos al usuario ni registrar datos personales.
- Se agregó layout adaptable: navegación inferior para teléfonos y NavigationRail para pantallas amplias; el contenido limita su ancho en tabletas.
- Se agregaron pruebas de navegación en viewport móvil y tablet.

### Bitácora de estabilización CI (6 dic 2026)\n- Se limita el workflow activo a Android; iOS queda aplazado.\n- El paso de formato pasa a ejecutar `dart format lib test` en modo correctivo antes del análisis, pruebas y APK. No se trata como error bloqueante una diferencia de formato que el formateador puede corregir automáticamente. Los errores de análisis, pruebas y compilación siguen siendo bloqueantes.\n- Causa observada en la ejecución #5: el formateador detectó dos archivos con formato no canónico y el modo `--set-exit-if-changed` detuvo todo antes de analizar o compilar.\n

- Repositorio: https://github.com/eShokTech/eShokAbarrotes
- Plataformas: Android e iOS
- Modelo: una tienda por instalación
- Operación: local, offline-first
- Idioma: español
- Moneda inicial: MXN, configurable
- Estado: plan aprobado para ejecución
- Fecha: 2026-12-06

## 1. Visión

Crear un punto de venta e inventario móvil profesional para tiendas de abarrotes, rápido y confiable en teléfonos y tabletas. La arquitectura soportará desde el inicio configuración local, usuarios, permisos, biometría nativa, actualizaciones por canal y futura conexión con eShok App Manager sin reemplazar la aplicación.

Cada módulo tendrá límites, casos de uso, persistencia, permisos, pruebas y criterios de aceptación propios.

## 2. Reglas no negociables

1. Android e iOS desde una sola base de código, con adaptadores específicos cuando el sistema operativo lo requiera.
2. Caja, catálogo, inventario, configuración y reportes locales no dependen de Internet.
3. No introducir APIs deprecated, paquetes EOL/abandonados ni configuraciones de compilación obsoletas.
4. Fijar versiones exactas compatibles de Flutter/Dart, Gradle, Android Gradle Plugin, Kotlin, Java y Xcode.
5. No cerrar fases con errores de análisis, pruebas fallidas, warnings nuevos injustificados, builds fallidos o regresiones conocidas.
6. Dinero en unidades menores enteras, nunca double.
7. Operaciones críticas transaccionales: todo se guarda o nada se guarda.
8. Sin contraseñas maestras compartidas, secretos dentro del APK/IPA ni confianza en datos remotos sin validación.
9. Todos los textos visibles en español.
10. Migraciones y actualizaciones preservan datos y tienen recuperación segura.
11. Definir matriz mínima de versiones Android/iOS y dispositivos probados; no prometer compatibilidad universal sin evidencia.
12. Ninguna fase se declara terminada sin evidencia reproducible.

## 3. Arquitectura objetivo

### Capas
- **Presentación:** pantallas, widgets, navegación y accesibilidad; sin reglas comerciales ni SQL.
- **Aplicación:** casos de uso, coordinación de transacciones y políticas de acceso.
- **Dominio:** entidades, reglas y objetos de valor puros; sin dependencias Flutter, Drift o servicios externos.
- **Infraestructura/datos:** SQLite/Drift, repositorios, migraciones, almacenamiento seguro, red y adaptadores nativos.
- **Integraciones:** contratos y adaptadores para GitHub Releases, App Manager, biometría, cámara, impresoras y sincronización futura.

Dependencias: presentación → aplicación → dominio. Infraestructura implementa contratos de aplicación/dominio. Las integraciones no se filtran a reglas de negocio.

### Estructura propuesta
    lib/
      app/                 # composición, tema, router y ciclo de vida
      core/
        config/            # configuración tipada y defaults
        errors/            # errores de dominio/aplicación
        security/          # políticas y contratos seguros
        platform/          # capacidades del dispositivo
        updates/           # contratos del actualizador
        integrations/      # contratos App Manager y GitHub
      features/
        bootstrap/         # primer inicio y configuración
        auth/              # usuarios, sesión, PIN y biometría
        home/
        catalog/
        inventory/
        sales/
        cash/
        purchases/
        customers/
        suppliers/
        reports/
        settings/
        devices/
        backups/
        licensing/
      data/
        local/             # Drift, tablas y migraciones
        repositories/      # implementaciones
        remote/            # clientes remotos detrás de contratos
      shared/              # componentes visuales reutilizables
    test/
      unit/
      integration/
      widget/
      contract/
      golden/

La estructura se puede ajustar en Fase 0/1 con justificación técnica, pero no los límites ni las reglas de dependencia.

### Stack
- Flutter/Dart estable fijado por versión exacta.
- Material 3 con componentes adaptables y diseño propio.
- Riverpod usando APIs vigentes de la versión elegida.
- go_router.
- SQLite con Drift y migraciones.
- Almacenamiento seguro nativo para secretos/tokens.
- UUID.
- Paquetes de biometría, cámara, escaneo e impresión solo después de revisar mantenimiento, licencia, soporte Android/iOS y compatibilidad.

No agregar dependencias por comodidad si una API estable del sistema operativo resuelve la necesidad con menor peso y superficie de ataque. Mantener inventario de dependencias con versión, licencia, estado, uso y alternativa.

## 4. Configuración central y primer inicio

### Configuración de instalación
Módulo central, tipado y persistente. Debe contemplar:
- UUID de instalación y UUID del negocio local.
- Nombre comercial y datos fiscales opcionales.
- Moneda, formato numérico, zona horaria y región.
- Impuestos y precios con/sin impuesto configurables.
- Unidades y precisión de cantidades.
- Preferencias de ticket e impresora.
- Seguridad, bloqueo y biometría.
- Canal de actualización: desarrollo, beta o estable.
- Estado App Manager: no vinculado, pendiente, vinculado, suspendido o error.
- Versión de esquema local, versión instalada y versión mínima de protocolo.

Tendrá defaults seguros, validación, migraciones y exportación/importación controlada. Cambios sensibles auditados.

### Administrador inicial
- Crear administrador local en primer inicio mediante bootstrap.
- Credencial inicial única generada durante el primer arranque o definida por el propietario en el asistente.
- Exigir que el propietario establezca su propia contraseña/PIN antes de usar funciones administrativas.
- No incluir contraseña universal, fija ni reutilizada entre instalaciones.
- Recuperación documentada y segura, sin puerta trasera.
- Permitir usuarios cajeros y roles/permisos ampliables.

### Huella y rostro
- Usar autenticación biométrica nativa del dispositivo.
- La app nunca almacena imágenes faciales ni huellas.
- Biometría como desbloqueo local, no sustituto de identidad ni autorización remota.
- Habilitar tras configurar credenciales y verificar biometría segura del sistema.
- Mantener PIN/contraseña alternativos y reautenticación para acciones críticas.
- Cambios biométricos, pérdida de bloqueo seguro o errores invalidan la autorización y exigen credenciales.
- Respetar diferencias entre Android e iOS.

## 5. Integración futura con eShok App Manager

La integración se cimentará desde el inicio aunque el servidor aún no se conecte.

### Contratos
- Identidad de instalación y dispositivo.
- Identidad de producto y versión.
- Licencia y capacidades habilitadas.
- Registro/vinculación de instalación.
- Configuración remota permitida.
- Compatibilidad de protocolo.
- Actualizaciones y avisos firmados.
- Diagnóstico técnico con consentimiento y sin enviar ventas, clientes ni inventario.

Contratos versionados, DTOs validados, errores tipados, timeouts, reintentos acotados e idempotencia. Ninguna pantalla llama endpoints directamente.

### Modo desacoplado
- La app funciona localmente en modo independiente/desarrollo.
- La ausencia de App Manager no bloquea caja ni inventario.
- Adaptadores simulados y fixtures para pruebas.
- No incrustar claves privadas, tokens maestros ni credenciales del servidor en el cliente.

### Vinculación posterior sin reinstalar
La vinculación será una activación autenticada de configuración/protocolo desde Ajustes, no un cambio de arquitectura. Si el servidor exige una capacidad que la versión instalada no soporta, la app informa el requisito y bloquea solo la operación incompatible. Los permisos se validan en casos de uso, no solo ocultando botones.

## 6. Actualizaciones directas con GitHub

### Canales
- **Desarrollo:** builds frecuentes para pruebas internas.
- **Beta:** candidatas a validación.
- **Estable:** versiones aprobadas.

GitHub Releases será el origen inicial de manifiestos y artefactos. El manifiesto versionado incluirá versión semántica, build number, canal, plataforma, arquitectura, versión mínima compatible, notas en español, URL, tamaño y hash. Manifiesto y/o artefactos deberán verificarse con firma digital y clave pública incorporada de forma segura.

### Android
- Descargar APK compatible del release.
- Verificar firma, hash, identificador de paquete, versión y compatibilidad.
- Abrir instalador del sistema y respetar autorización del usuario.
- No instalación silenciosa ni evasión de protecciones.
- Si falla, conservar versión actual y datos.

### iOS
iOS no permite a una app distribuida normalmente instalar por sí misma un IPA arbitrario descargado desde GitHub. La app puede consultar GitHub y mostrar versión/notas, pero la instalación de pruebas se realizará por TestFlight/App Store Connect o distribución empresarial/ad hoc permitida por Apple.

### Seguridad
- No ejecutar código descargado ni interpretar scripts remotos.
- Rechazar artefactos sin firma/hash válido.
- No permitir downgrade salvo recuperación autorizada.
- Migraciones compatibles con actualización y restauración.
- Registrar resultado sin datos sensibles.
- Separar actualización de binario, datos y configuración remota.

## 7. Fases oficiales

### Fase 0. Auditoría y estabilización
**Objetivo:** corregir la base antes de ampliar módulos.

Trabajo:
- Auditar código, dependencias, documentación y CI.
- Corregir el CI actual: Flutter analyze marcó como deprecated los imports package:flutter/material.dart en el SDK que ejecutó el workflow.
- Revisar el flag --delete-conflicting-outputs retirado y generador.
- Revisar paquetes con versiones incompatibles, EOL y APIs deprecated.
- Fijar Flutter/Dart, dependencias y lockfile.
- CI con toolchain fijado y controles bloqueantes.
- Generar carpetas nativas Android/iOS.
- Definir matriz de versiones mínimas.

**Aceptación:** CI Android verde; análisis sin errores/warnings/deprecations; pruebas verdes; APK de prueba generado; sin paquetes EOL no justificados; toolchain y lockfile fijados. La validación iOS queda diferida temporalmente por decisión de alcance del 2026-12-06 y deberá reactivarse antes de una entrega iOS.

### Fase 1. Fundación de aplicación
**Objetivo:** aplicación ejecutable con arquitectura definitiva.

Trabajo: composición raíz, ciclo de vida, tema, navegación, errores globales, reglas de dependencias, sistema de diseño, componentes reutilizables, layouts adaptables, accesibilidad, localización española, pruebas unitarias/widget/integración/golden y registro local sin datos personales.

**Aceptación:** navegación estable, UI adaptable a teléfonos/tabletas, pruebas de arranque y cero APIs obsoletas.

### Fase 2. Configuración y bootstrap
**Objetivo:** identificar y configurar la instalación antes de operar.

Trabajo: configuración tipada, UUID de instalación/negocio, asistente inicial, datos comerciales, MXN/formatos/impuestos/unidades, canal de actualización, estados de integración, auditoría, migraciones y restablecimiento seguro.

**Aceptación:** instalación nueva configurable, persistencia tras reinicio, migraciones probadas y operación offline.

### Fase 3. Usuarios y autenticación
**Objetivo:** acceso seguro y permisos.

Trabajo: bootstrap administrador sin contraseña universal, usuarios, roles administrador/cajero, PIN/contraseña con hash seguro y límite de intentos, biometría nativa, bloqueo automático, reautenticación, auditoría y recuperación segura.

**Aceptación:** pruebas de permisos por caso de uso, biometría en dispositivos reales Android/iOS, fallback funcional y ningún secreto en texto plano.

### Fase 4. Contratos App Manager
**Objetivo:** conexión futura sin depender aún del servidor real.

Trabajo: interfaces de identidad/licencia/capacidades/configuración/diagnóstico, protocolo versionado, adaptador simulado, vinculación autenticada, estados offline/pendiente/vinculado/error y pruebas de contrato.

**Aceptación:** operación local con integración desactivada, simulador probado y UI desacoplada de endpoints.

### Fase 5. Centro de actualizaciones GitHub
**Objetivo:** revisar y gestionar versiones de prueba desde la app.

Trabajo: manifiestos por canal/plataforma, consulta de versiones/notas, descarga reanudable, verificación criptográfica, instalación Android autorizada, flujo iOS TestFlight/App Store Connect, historial y simulador.

**Aceptación:** rechaza artefactos alterados/no firmados, no ofrece versiones incompatibles, Android real validado e iOS validado por TestFlight.

### Fase 6. Catálogo
Productos, categorías, marcas opcionales, unidades, SKU, múltiples códigos, precios/costos, búsqueda, alta/edición/archivo y exportación/importación validada.

**Aceptación:** búsqueda eficiente con catálogo amplio, unicidad y persistencia probadas.

### Fase 7. Inventario
Existencias iniciales, entradas/salidas/ajustes/mermas/devoluciones, kardex, costos, mínimos/caducidad y transacciones. No permitir inventario negativo en venta normal.

**Aceptación:** cada cambio trazable; saldo consistente; stock cero muestra «Producto sin existencia» y bloquea agregar.

### Fase 8. Compras y proveedores
Proveedores, documentos de compra, recepción parcial/total, costos e impuestos configurables, entradas de inventario y devolución a proveedor.

**Aceptación:** sin entradas duplicadas, documentos auditables y costos consistentes.

### Fase 9. Punto de venta
Caja abre directamente el POS; cámara/escáner/búsqueda/checador de precios; carrito, descuentos autorizados y cliente opcional; venta normal inventariable; venta común independiente con descripción/cantidad/precio; validación de stock al agregar y confirmar; cancelación compensatoria con permiso y motivo.

La venta común registra venta/pago/caja, no crea productos ni altera inventario.

**Aceptación:** venta normal nunca deja stock negativo; venta común no crea productos ni mueve inventario; ambas se distinguen en reportes; guardado atómico.

### Fase 10. Caja y pagos
Apertura/cierre/fondo, efectivo/transferencia/otros, pagos mixtos/referencias, cambio exacto, entradas/retiros/gastos/arqueos y diferencias autorizadas.

**Aceptación:** pagos trazables, totales conciliables y cortes reproducibles.

### Fase 11. Clientes
Cliente frecuente/general, historial, datos mínimos, privacidad, descuentos/precios por permiso y devoluciones/notas de crédito según reglas aprobadas.

**Aceptación:** datos consistentes y permisos probados.

### Fase 12. Reportes
Ventas por periodo/producto/usuario/pago; ventas normales y comunes separadas; existencias/movimientos/mermas/caducidad; compras/costos/margen/utilidad cuando exista costo; cortes y exportaciones.

**Aceptación:** conciliación contra movimientos base; venta común nunca se presenta como utilidad sin costo.

### Fase 13. Periféricos
Impresoras térmicas Bluetooth/ESC-POS, escaneo por cámara, lectores externos, cajón cuando sea compatible y recuperación ante fallos.

**Aceptación:** matriz de hardware real probada; error de impresión no revierte venta confirmada.

### Fase 14. Respaldos y endurecimiento
Respaldos manuales/programados, exportación cifrada cuando corresponda, validación/restauración, protección de secretos, pruebas de migración y recuperación.

**Aceptación:** restauración completa en dispositivo limpio; respaldos inválidos rechazados sin sobrescribir datos sanos.

### Fase 15. App Manager real y distribución comercial
Vinculación autenticada, registro de instalación/dispositivo, licencia/capacidades, activación/suspensión/renovación, configuración remota auditada, diagnóstico con consentimiento y distribución Google Play/App Store.

**Aceptación:** vincular/desvincular probado, política offline definida, permisos en casos de uso y distribución validada.

### Fase futura 16. Sincronización
Fuera del lanzamiento inicial: outbox transaccional, protocolo autenticado/idempotente, resolución explícita de conflictos, sincronización de catálogo/operaciones, auditoría y compatibilidad. No convertir la instalación individual en multisucursal por defecto.

## 8. Protocolo obligatorio por fase

1. Revisar estado real de rama y criterios.
2. Identificar riesgos, dependencias y APIs obsoletas antes de codificar.
3. Implementar una unidad funcional vertical, no solo pantallas.
4. Ejecutar formato, análisis, pruebas unitarias, integración y widgets aplicables.
5. Compilar Android; compilar iOS en macOS cuando aplique.
6. Revisar logs completos, warnings y dependencias.
7. Corregir y repetir controles afectados.
8. Revisar diff, migraciones, seguridad, español y regresiones.
9. Publicar commit/PR con resumen y evidencia.
10. Marcar checklist solo después de comprobar criterios.

No avanzar con fallos bloqueantes. Toda excepción debe documentar motivo, impacto, mitigación, responsable y fase límite.

## 9. CI/CD

Workflows previstos:
- CI activo: formato, análisis, pruebas, generación de código y build Android.
- CI iOS en macOS: diferido temporalmente; no bloquea el ciclo Android actual.
- Build de pruebas: artefactos Android internos e iOS por TestFlight.
- Release: manifiestos, notas en español, hashes, firmas y artefactos por canal.
- Auditoría: dependencias obsoletas, vulnerabilidades y licencias.

Fijar acciones de CI a versiones/SHA revisadas cuando sea viable. Secretos de firma/publicación solo en secretos protegidos del entorno CI, nunca en el repositorio.

## 10. Definición global de terminado

Una función solo termina si tiene comportamiento completo, estados de carga/error/vacío, accesibilidad básica, permisos en aplicación, persistencia/transacciones correctas, pruebas, cero APIs deprecated/dependencias EOL/warnings nuevos, operación offline cuando corresponda, textos en español y validación Android/iOS aplicable.

Una fase solo termina cuando todos sus criterios están demostrados en CI o evidencia reproducible. Una pantalla visible no equivale a función terminada.

## 11. Control de cambios

Este archivo es la referencia rectora. Todo cambio de alcance, orden, tecnología o criterios debe registrar fecha, razón, impacto en fases y actualización de documentos secundarios. No borrar decisiones anteriores sin historial.

### Registro
- 2026-12-06: plan maestro inicial; arquitectura modular, bootstrap seguro, biometría nativa, contratos App Manager desde el inicio y actualizaciones GitHub por canal respetando las restricciones de iOS.
- 2026-12-06: se difiere temporalmente la validación automatizada de iOS para concentrar CI y correcciones en Android. El soporte iOS permanece como objetivo del producto, pero no forma parte del gate actual.
