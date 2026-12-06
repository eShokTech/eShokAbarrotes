import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:eshok_abarrotes/data/local/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temporaryDirectory;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'eshok_abarrotes_test_',
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test('crea el esquema local al iniciar por primera vez', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());

    expect(await database.select(database.products).get(), isEmpty);
    expect(await database.select(database.sales).get(), isEmpty);
    expect(await database.select(database.saleLines).get(), isEmpty);
    expect(await database.select(database.businessSettings).get(), isEmpty);

    await database.close();
  });

  test('conserva los productos después de cerrar y reabrir la base', () async {
    final file = File('${temporaryDirectory.path}/persistencia.sqlite');
    final firstDatabase = AppDatabase.forTesting(NativeDatabase(file));

    await firstDatabase.into(firstDatabase.products).insert(
      ProductsCompanion.insert(
        id: 'product-1',
        name: 'Agua natural',
        priceCents: 1500,
        createdAt: DateTime.utc(2026, 12, 6),
        updatedAt: DateTime.utc(2026, 12, 6),
      ),
    );
    await firstDatabase.close();

    final reopenedDatabase = AppDatabase.forTesting(NativeDatabase(file));
    final products = await reopenedDatabase.select(
      reopenedDatabase.products,
    ).get();

    expect(products, hasLength(1));
    expect(products.single.id, 'product-1');
    expect(products.single.name, 'Agua natural');
    expect(products.single.priceCents, 1500);

    await reopenedDatabase.close();
  });

  test('revierte una transacción incompleta sin dejar registros parciales', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());

    await expectLater(
      database.transaction(() async {
        await database.into(database.products).insert(
          ProductsCompanion.insert(
            id: 'product-rollback',
            name: 'Producto temporal',
            priceCents: 100,
            createdAt: DateTime.utc(2026, 12, 6),
            updatedAt: DateTime.utc(2026, 12, 6),
          ),
        );
        throw StateError('Forzar rollback de prueba');
      }),
      throwsA(isA<StateError>()),
    );

    expect(await database.select(database.products).get(), isEmpty);
    await database.close();
  });

  test('guarda la configuración del negocio en la base local', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final now = DateTime.utc(2026, 12, 6);

    await database.into(database.businessSettings).insert(
      BusinessSettingsCompanion.insert(
        id: const Value(1),
        installationId: '12345678-1234-4234-8234-123456789012',
        businessId: '22345678-1234-4234-8234-123456789012',
        businessName: 'Abarrotes La Esquina',
        currencyCode: const Value('MXN'),
        createdAt: now,
        updatedAt: now,
      ),
    );

    final settings = await database.select(database.businessSettings).getSingle();

    expect(settings.businessName, 'Abarrotes La Esquina');
    expect(settings.currencyCode, 'MXN');
    expect(settings.onboardingCompleted, isFalse);

    await database.close();
  });
}
