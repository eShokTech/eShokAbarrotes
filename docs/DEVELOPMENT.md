# Desarrollo local

## Requisitos
- Flutter estable instalado.
- Android Studio/Android SDK para Android.
- macOS con Xcode para compilar y firmar iOS.

## Crear plataformas nativas
El repositorio conserva el código compartido Flutter. Desde la raíz del proyecto, genera los directorios nativos:

```bash
flutter create --platforms=android,ios .
```

## Instalar y generar código
```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

## Ejecutar
```bash
flutter run
```

Drift genera `lib/data/local/app_database.g.dart`; no se edita manualmente. El flujo de integración continua ejecuta la generación antes del análisis y las pruebas.

## Estado del primer esqueleto
Incluye tema Material 3, navegación inicial, pestañas Inicio/Caja/Inventario, esquema local inicial para productos y ventas y un modelo de partida que distingue venta inventariable de venta común. Las pantallas y operaciones de caja/inventario todavía son estructura inicial, no módulos comerciales terminados.
