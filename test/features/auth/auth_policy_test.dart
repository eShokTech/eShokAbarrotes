import 'package:eshok_abarrotes/features/auth/domain/auth_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Política de acceso', () {
    test('normaliza nombres de usuario', () {
      expect(normalizeUsername('  Tienda.Caja  '), 'tienda.caja');
      expect(usernameFromDisplayName('María Pérez'), 'maria.perez');
      expect(isValidUsername('tienda.caja'), isTrue);
      expect(isValidUsername('x'), isFalse);
    });
    test('valida PIN de seis números', () {
      expect(isValidPin('123456'), isTrue);
      expect(isValidPin('12345'), isFalse);
    });
    test('deriva hashes con salt individual y compara de forma segura', () {
      final firstSalt = createSalt();
      final secondSalt = createSalt();
      expect(firstSalt, isNot(secondSalt));
      final first = derivePinHash('123456', firstSalt);
      final second = derivePinHash('123456', secondSalt);
      expect(first, isNot(second));
      expect(constantTimeEquals(first, derivePinHash('123456', firstSalt)), isTrue);
      expect(constantTimeEquals(first, second), isFalse);
    });
    test('el hash asíncrono conserva compatibilidad con el hash existente', () async {
      final salt = createSalt();
      final synchronous = derivePinHash('123456', salt);
      final asynchronous = await derivePinHashAsync('123456', salt);
      expect(asynchronous, synchronous);
    });
    test('la cuenta principal y el Administrador pueden usar biometría', () {
      expect(UserRole.administrator.canUseBiometrics, isTrue);
      expect(UserRole.fromStorage('owner'), UserRole.administrator);
      expect(UserRole.cashier.canUseBiometrics, isFalse);
      expect(UserRole.inventory.canUseBiometrics, isFalse);
      expect(UserRole.viewer.canUseBiometrics, isFalse);
    });
    test('asigna permisos mínimos por rol', () {
      expect(hasPermission(UserRole.cashier, AppPermission.sell), isTrue);
      expect(hasPermission(UserRole.cashier, AppPermission.manageUsers), isFalse);
      expect(hasPermission(UserRole.inventory, AppPermission.manageInventory), isTrue);
      expect(hasPermission(UserRole.viewer, AppPermission.sell), isFalse);
    });
  });
}
