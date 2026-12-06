# Desarrollo local

## Toolchain oficial

- Flutter **3.50.2 stable**.
- Dart **3.14.2**, incluido en Flutter 3.50.2.
- Android Studio y Android SDK para compilar Android.

La versión de Flutter está fijada también en el workflow de GitHub Actions. La validación automatizada activa se limita a Android; iOS queda fuera del ciclo actual.

## Preparar Android

Desde la raíz del proyecto:

```bash
flutter create --platforms=android .
```

## Instalar, generar y validar

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
dart analyze --fatal-infos --fatal-warnings
flutter test
flutter build apk --debug
```

Drift genera `lib/data/local/app_database.g.dart`; no se edita manualmente. El flujo de CI aplica `dart format` antes del análisis, pruebas y compilación para que diferencias de formato no bloqueen la validación del APK.

## Versiones de persistencia y generación

Las versiones están alineadas con la guía oficial de instalación de Drift para evitar incompatibilidades entre el generador y build_runner:

- `drift: 2.35.4`
- `drift_flutter: 0.3.1`
- `drift_dev: 2.35.3`
- `intl: 0.20.3` (requerido por `material_ui` y el paquete de localizaciones del SDK)
- `build_runner: 2.16.2`

No actualizar una de estas dependencias de forma aislada. Revisar primero la matriz de compatibilidad publicada por Drift y ejecutar toda la validación Android.

## Diseño desacoplado

Desde Flutter 3.50 se usan los paquetes independientes `material_ui` y `cupertino_ui`. No volver a importar `package:flutter/material.dart` ni `package:flutter/cupertino.dart`, porque esas bibliotecas del SDK están deprecated.

## Estado del esqueleto

Incluye tema Material 3, navegación inicial, pestañas Inicio/Caja/Inventario, esquema local inicial para productos y ventas y un modelo de partida que distingue venta inventariable de venta común. Las pantallas y operaciones de caja/inventario todavía son estructura inicial, no módulos comerciales terminados.
