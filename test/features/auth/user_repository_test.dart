import 'package:drift/native.dart';
import 'package:eshok_abarrotes/data/local/app_database.dart';
import 'package:eshok_abarrotes/features/auth/data/user_repository.dart';
import 'package:eshok_abarrotes/features/auth/domain/auth_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late UserRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = UserRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('la cuenta Propietario puede habilitar biometría como cuenta principal', () async {
    final owner = await repository.createUser(
      displayName: 'Propietario principal',
      pin: '123456',
      role: UserRole.owner,
    );

    await repository.setBiometricEnabled(owner.id, true, actorUserId: owner.id);
    final saved = await repository.findById(owner.id);

    expect(saved!.biometricEnabled, isTrue);
  });

  test('los usuarios operativos no pueden habilitar biometría', () async {
    final cashier = await repository.createUser(
      displayName: 'Cajero',
      pin: '123456',
      role: UserRole.cashier,
    );

    await expectLater(
      repository.setBiometricEnabled(cashier.id, true, actorUserId: cashier.id),
      throwsA(isA<UserValidationException>()),
    );
  });
}
