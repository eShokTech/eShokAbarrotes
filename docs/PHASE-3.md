# Fase 3: centro de actualizaciones Android

## Objetivo
Permitir que el usuario compruebe, descargue y solicite la instalación de nuevas versiones de eShokAbarrotes desde la propia aplicación, usando GitHub Releases como origen inicial.

Esta fase se adelanta por decisión de producto del 2026-12-06. El motivo es habilitar ciclos cortos de instalación y prueba en el dispositivo real antes de desarrollar autenticación y vinculación empresarial.

## Implementado en la primera entrega
- [x] Servicio para consultar GitHub Releases públicos.
- [x] Selección de releases por canal estable, beta y desarrollo.
- [x] Contrato JSON versionado y validación estricta de applicationId, canal, semver, versionCode, tamaño, URL HTTPS y SHA-256.
- [x] Descarga por streaming a archivo temporal, límite de 250 MB, progreso y limpieza de descargas incompletas.
- [x] Verificación SHA-256 antes de exponer el APK para instalación.
- [x] Pantalla Actualizaciones accesible desde Configuración de la tienda.
- [x] Presentación de versión instalada, código, notas, tamaño y progreso.
- [x] Apertura del instalador de Android mediante open_filex; la confirmación final pertenece al sistema.
- [x] Pruebas unitarias del manifiesto y del flujo de descarga/integridad.
- [ ] Probar el instalador en un Android real.
- [ ] Probar actualización sobre la versión anterior conservando datos.
- [ ] Verificar huella de certificado y applicationId del APK generado en CI.

## Flujo del usuario
1. Abrir Configuración > Actualizaciones.
2. Ver versión instalada y canal seleccionado.
3. Consultar actualizaciones disponibles.
4. Leer notas y requisitos de la versión.
5. Descargar el APK con indicador de progreso.
6. La app valida el manifiesto, versión, tamaño y SHA-256.
7. El usuario pulsa Instalar y Android abre su instalador oficial.
8. El usuario autoriza la instalación cuando el sistema lo solicite.
9. Al volver a abrir la app, se muestra la versión instalada.

## Canales
- Estable: releases no marcados como prerelease.
- Beta: releases prerelease cuyo tag contiene `-beta`.
- Desarrollo: releases prerelease cuyo tag comienza con `dev-`.
- El canal se conserva desde la configuración de fase 2. Las instalaciones nuevas usan Desarrollo por defecto durante la etapa de pruebas; el usuario puede cambiar a Beta o Estable desde Configuración.
- Un canal no debe recibir artefactos de otro canal por error.
- El workflow publica automáticamente un prerelease de desarrollo solo después de que el análisis, pruebas y compilación hayan pasado en un push a main.
- Los PR y ejecuciones manuales de CI no publican releases.

## Identidad de aplicación y firma de desarrollo
- applicationId fijado en `com.eshoktech.eshok_abarrotes`.
- versionCode usa el número de ejecución de GitHub Actions, por lo que crece de forma monotónica en el workflow.
- Para mantener actualizaciones entre APKs de CI se genera una clave de depuración persistente en el primer build exitoso y se conserva como asset de un GitHub Release interno separado; no se guarda en el repositorio.
- La clave de desarrollo es deliberadamente pública y solo sirve para pruebas internas. No debe firmar una versión comercial ni una publicación de producción.
- La versión instalada antes de esta fase se firmó con una clave efímera del runner y tenía otro applicationId. Se debe desinstalar una sola vez e instalar el nuevo APK para establecer la identidad persistente.
- La firma de producción deberá ser independiente, privada, almacenada fuera del repositorio y gestionada mediante secretos/entorno protegido antes de cualquier distribución comercial.

## Seguridad y límites
- El manifiesto debe provenir del repositorio oficial y del canal elegido.
- La descarga se limita a URLs HTTPS de GitHub Releases.
- El hash detecta corrupción, pero no sustituye la firma del APK.
- Android comprueba la firma del paquete al instalar. Una actualización solo se aplica si coincide la identidad de paquete y certificado.
- Se declara `REQUEST_INSTALL_PACKAGES` porque la función central es descargar y solicitar instalación iniciada por el usuario fuera de Google Play. Si se decide publicar en Google Play, revisar su política de permisos antes de distribuir.
- No hay instalación silenciosa ni bypass de confirmación del sistema.
- La aplicación sigue funcionando sin Internet.
- Un fallo de GitHub o de red no altera la instalación actual.
- iOS queda fuera de esta fase; su distribución se hará mediante TestFlight/App Store Connect o mecanismos oficiales de Apple.

## Manifiesto
El contrato `eshok-abarrotes-update.json` contiene: `schemaVersion`, `applicationId`, `version`, `versionCode`, `channel`, `minSupportedVersionCode`, `apkUrl`, `sha256`, `sizeBytes`, `releaseNotes` y `publishedAt`.

El parser rechaza campos requeridos ausentes, tipos inválidos, URL no HTTPS de GitHub Releases, hash mal formado, canales desconocidos, versión incompatible y tamaño fuera del límite.

## Criterios de salida
1. La app instalada consulta el canal correcto y muestra versiones disponibles.
2. Un manifiesto inválido, hash incorrecto, canal incompatible o versión inferior se rechaza sin abrir el instalador.
3. La descarga incompleta o alterada se elimina y no se ofrece para instalación.
4. Una APK nueva, firmada con la misma clave y con versionCode superior, se instala encima de la anterior conservando datos locales.
5. La app no solicita permisos de instalación hasta que el usuario decide instalar.
6. Los errores de red, GitHub, almacenamiento y permisos se presentan en español y no bloquean el uso normal.
7. Pruebas unitarias para parser/manifiesto, comparación de versiones, hash y errores.
8. Prueba Android de integración para FileProvider/intent e instalación sobre versión previa, documentando cualquier paso manual del instalador.
9. CI Android verde y prerelease de desarrollo descargable.

