# Fase 3: centro de actualizaciones Android

## Objetivo
Permitir que el usuario compruebe, descargue y solicite la instalación de nuevas versiones de eShokAbarrotes desde la propia aplicación, usando GitHub Releases como origen inicial.

Esta fase se adelanta por decisión de producto del 2026-12-06. El motivo es habilitar ciclos cortos de instalación y prueba en el dispositivo real antes de desarrollar autenticación y vinculación empresarial.

## Flujo del usuario
1. Abrir Ajustes > Actualizaciones.
2. Ver versión instalada y canal seleccionado.
3. Consultar actualizaciones disponibles.
4. Leer notas y requisitos de la versión.
5. Descargar el APK con indicador de progreso.
6. La app valida el manifiesto, versión y SHA-256.
7. El usuario pulsa Instalar y Android abre su instalador oficial.
8. El usuario autoriza la instalación cuando el sistema lo solicite.
9. Al volver a abrir la app, se muestra la versión instalada.

## Canales
- Estable: releases marcados como latest/estable.
- Beta: releases prerelease etiquetados beta.
- Desarrollo: builds de pruebas publicados explícitamente para ese canal.
- El canal se conserva desde la configuración de fase 2.
- Un canal no debe recibir artefactos de otro canal por error.

## Manifiesto
El contrato tendrá versión propia y campos obligatorios: schemaVersion, version, versionCode, channel, minSupportedVersionCode, apkUrl, sha256, releaseNotes y publishedAt. El parser rechazará campos requeridos ausentes, tipos inválidos, URL no HTTPS, hash mal formado, canales desconocidos y versiones inconsistentes.

## Identidad de instalación y firma
- applicationId estable, definido explícitamente y documentado.
- versionCode monotónico.
- Certificado de firma persistente entre actualizaciones.
- Nunca depender de la debug keystore efímera creada por GitHub-hosted runners.
- La clave privada no se guarda en Git.
- El pipeline debe usar secretos protegidos o un flujo seguro de firma.
- APKs ya instalados solo se actualizan si Android valida mismo applicationId y certificado compatible.
- La instalación se entrega al instalador Android por FileProvider/content URI con permiso temporal de lectura.

## Restricciones
- No hay instalación silenciosa ni bypass de confirmación del sistema.
- El permiso de instalar apps desconocidas se solicita/explica solo al iniciar una instalación elegida por el usuario.
- La aplicación sigue funcionando sin Internet.
- Un fallo de GitHub o de red no altera la instalación actual.
- iOS queda fuera de esta fase; su distribución se hará mediante TestFlight/App Store Connect o mecanismos oficiales Apple.

## Pruebas obligatorias
- Parser y validación del manifiesto.
- Selección de canal.
- Comparación de versiones y bloqueo de downgrade.
- Verificación SHA-256.
- Rechazo de URL, hash y esquema inválidos.
- Descarga cancelada, fallida y completada.
- Manejo de falta de almacenamiento y ausencia de permiso.
- Verificación de applicationId y huella del certificado en artefactos de CI.
- Prueba de actualización sobre instalación previa conservando base SQLite y preferencias.
- CI Android completo y APK de prueba descargable.

## Criterio de salida
La fase no se cierra hasta que se demuestre en un Android real que una versión nueva se instala sobre la anterior sin desinstalar la app ni perder datos, y que las validaciones de manifiesto/hash/canal impiden instalar un artefacto inválido.
