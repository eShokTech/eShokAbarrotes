import 'dart:developer' as developer;

/// Registro técnico local. No debe recibir nombres, teléfonos, ventas ni tokens.
abstract final class AppLogger {
  static const _name = 'eShokAbarrotes';

  static void error(
    String scope,
    Object error,
    StackTrace stackTrace,
  ) {
    developer.log(
      'Error no controlado en: $scope',
      name: _name,
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
  }

  static void info(String event) {
    developer.log(event, name: _name);
  }
}
