import 'package:eshok_abarrotes/features/auth/domain/auth_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Política de acceso', () {
    test('normaliza nombres de usuario', () {
      expect(normalizeUsername('  Tienda.Caja  '), 'tienda.caja');
      expect(isValidUsername('tienda.caja'), isTrue);
      expect(isValidUsername('x'), isFalse);
    });
    test('valida PIN y contraseña', () {
      expect(isValidPin('123456'), isTrue);
      expect(isValidPin('12345'), isFalse);
      expect(isValidPassword('claveSegura2026'), isTrue);
      expect(isValidPassword('corta'), isFalse);
    });
    test('deriva hashes con salt individual y compara de forma segura', () {
      final firstSalt = createSalt();
      final secondSalt = createSalt();
      expect(firstSalt, isNot(secondSalt));
      final first = derivePasswordHash('claveSegura2026', firstSalt);
      final second = derivePasswordHash('claveSegura2026', secondSalt);
      expect(first, isNot(second));
      expect(constantTimeEquals(first, derivePasswordHash('claveSegura2026', firstSalt)), isTrue);
      expect(constantTimeEquals(first, second), isFalse);
    });
    test('asigna permisos mínimos por rol', () {
      expect(hasPermission(UserRole.cashier, AppPermission.sell), isTrue);
      expect(hasPermission(UserRole.cashier, AppPermission.manageUsers), isFalse);
      expect(hasPermission(UserRole.inventory, AppPermission.manageInventory), isTrue);
      expect(hasPermission(UserRole.viewer, AppPermission.sell), isFalse);
    });
  });
}
