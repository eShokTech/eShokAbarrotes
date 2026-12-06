# Desarrollo local

## Toolchain oficial

- Flutter **3.50.2 stable**.
- Dart **3.14.2**, incluido en Flutter 3.50.2.
- Android Studio y Android SDK para Android.
- macOS con Xcode para compilar y firmar iOS.

La versión de Flutter está fijada también en el workflow de GitHub Actions. No cambiarla sin validar ambos targets.

## Preparar plataformas nativas

Desde la raíz del proyecto:

```bash
flutter create --platforms=android,ios .
```

## Instalar, generar y validar

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
dart analyze --fatal-infos --fatal-warnings
flutter test
flutter build apk --debug
```

Para validar iOS en macOS:

```bash
flutter build ios --simulator --no-codesign
```

Drift genera `lib/data/local/app_database.g.dart`; no se edita manualmente.

## Diseño desacoplado

Desde Flutter 3.50 se usan los paquetes independientes `material_ui` y `cupertino_ui`. No volver a importar `package:flutter/material.dart` ni `package:flutter/cupertino.dart`, porque esas bibliotecas del SDK están deprecated.

## Estado del esqueleto

Incluye tema Material 3, navegación inicial, pestañas Inicio/Caja/Inventario, esquema local inicial para productos y ventas y un modelo de partida que distingue venta inventariable de venta común. Las pantallas y operaciones de caja/inventario todavía son estructura inicial, no módulos comerciales terminados.
