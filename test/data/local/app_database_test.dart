import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:eshok_abarrotes/data/local/app_database.dart';
import 'package:eshok_abarrotes/features/bootstrap/data/business_settings_repository.dart';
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
    expect(await database.select(database.settingsAuditLogs).get(), isEmpty);
    expect(await database.select(database.stockCounts).get(), isEmpty);
    expect(await database.select(database.inventoryPreferences).get(), isEmpty);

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

  test('actualiza el canal de actualizaciones y audita el cambio', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final repository = BusinessSettingsRepository(database);
    await repository.save(
      businessName: 'Tienda de prueba',
      currencyCode: 'MXN',
      taxEnabled: false,
      taxRateBasisPoints: 0,
      pricesIncludeTax: true,
    );
    await repository.save(
      businessName: 'Tienda de prueba',
      currencyCode: 'MXN',
      taxEnabled: false,
      taxRateBasisPoints: 0,
      pricesIncludeTax: true,
      updateChannel: 'beta',
    );
    final settings = await repository.getCurrent();
    final audit = await database.select(database.settingsAuditLogs).get();
    expect(settings!.updateChannel, 'beta');
    expect(audit.map((entry) => entry.settingKey), contains('updateChannel'));
    await database.close();
  });

  test('migra instalaciones antiguas de stable a development sin borrar datos', () async {
    final file = File('${temporaryDirectory.path}/migracion-canal.sqlite');
    final initialDatabase = AppDatabase.forTesting(NativeDatabase(file));
    final repository = BusinessSettingsRepository(initialDatabase);
    await repository.save(
      businessName: 'Tienda existente',
      currencyCode: 'MXN',
      taxEnabled: false,
      taxRateBasisPoints: 0,
      pricesIncludeTax: true,
      updateChannel: 'stable',
    );
    await initialDatabase.into(initialDatabase.products).insert(
      ProductsCompanion.insert(
        id: 'migration-product',
        name: 'Producto conservado',
        priceCents: 1000,
        createdAt: DateTime.utc(2026, 12, 6),
        updatedAt: DateTime.utc(2026, 12, 6),
      ),
    );
    await initialDatabase.customStatement('PRAGMA user_version = 8');
    await initialDatabase.close();

    final migratedDatabase = AppDatabase.forTesting(NativeDatabase(file));
    final migratedSettings =
        await BusinessSettingsRepository(migratedDatabase).getCurrent();
    final products = await migratedDatabase.select(
      migratedDatabase.products,
    ).get();

    expect(migratedSettings!.updateChannel, 'development');
    expect(products.map((product) => product.id), contains('migration-product'));
    await migratedDatabase.close();
  });

  test('restablece ajustes sin borrar productos ni identificadores', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final repository = BusinessSettingsRepository(database);
    await repository.save(
      businessName: 'Tienda de prueba',
      currencyCode: 'MXN',
      taxEnabled: false,
      taxRateBasisPoints: 0,
      pricesIncludeTax: true,
      updateChannel: 'beta',
    );
    final before = await repository.getCurrent();
    await database.into(database.products).insert(
      ProductsCompanion.insert(
        id: 'kept-product',
        name: 'Producto conservado',
        priceCents: 2500,
        createdAt: DateTime.utc(2026, 12, 6),
        updatedAt: DateTime.utc(2026, 12, 6),
      ),
    );
    await repository.resetToSetup();
    final after = await repository.getCurrent();
    final products = await database.select(database.products).get();
    expect(after!.onboardingCompleted, isFalse);
    expect(after.businessName, 'Mi tienda');
    expect(after.updateChannel, 'development');
    expect(after.installationId, before!.installationId);
    expect(after.businessId, before.businessId);
    expect(products, hasLength(1));
    expect(products.single.id, 'kept-product');
    expect(await database.select(database.settingsAuditLogs).get(), isNotEmpty);
    await database.close();
  });

  test('guarda la configuración del negocio en la base local', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final repository = BusinessSettingsRepository(database);

    await repository.save(
      businessName: 'Abarrotes La Esquina',
      currencyCode: 'MXN',
      taxEnabled: false,
      taxRateBasisPoints: 0,
      pricesIncludeTax: true,
    );

    final settings = await database.select(database.businessSettings).getSingle();

    expect(settings.businessName, 'Abarrotes La Esquina');
    expect(settings.currencyCode, 'MXN');
    expect(settings.onboardingCompleted, isTrue);
    expect(settings.localeCode, 'es_MX');
    expect(settings.defaultUnit, 'pza');

    await database.close();
  });

  test('editar configuración conserva IDs y registra auditoría', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final repository = BusinessSettingsRepository(database);

    await repository.save(
      businessName: 'Abarrotes La Esquina',
      currencyCode: 'MXN',
      taxEnabled: false,
      taxRateBasisPoints: 0,
      pricesIncludeTax: true,
    );
    final original = await repository.getCurrent();

    await repository.save(
      businessName: 'Abarrotes La Esquina 2',
      currencyCode: 'MXN',
      taxEnabled: true,
      taxRateBasisPoints: 1600,
      pricesIncludeTax: true,
      timezoneId: 'America/Matamoros',
      localeCode: 'es_MX',
      quantityDecimalPlaces: 2,
      defaultUnit: 'kg',
    );

    final updated = await repository.getCurrent();
    final audit = await database.select(database.settingsAuditLogs).get();

    expect(updated!.installationId, original!.installationId);
    expect(updated.businessId, original.businessId);
    expect(updated.businessName, 'Abarrotes La Esquina 2');
    expect(updated.timezoneId, 'America/Matamoros');
    expect(updated.quantityDecimalPlaces, 2);
    expect(updated.defaultUnit, 'kg');
    expect(audit.map((entry) => entry.settingKey), contains('businessName'));
    expect(audit.map((entry) => entry.settingKey), contains('defaultUnit'));

    await database.close();
  });
  test('migra esquema v10 a v11 y conserva productos y movimientos', () async {
    final file = File('${temporaryDirectory.path}/migracion-inventario-v10.sqlite');
    final original = AppDatabase.forTesting(NativeDatabase(file));
    await original.into(original.products).insert(ProductsCompanion.insert(
      id: 'kept-stock-product', name: 'Producto previo', priceCents: 1200,
      stockQuantity: const Value(6),
      createdAt: DateTime.utc(2026, 12, 7), updatedAt: DateTime.utc(2026, 12, 7),
    ));
    await original.into(original.stockMovements).insert(StockMovementsCompanion.insert(
      id: 'kept-movement', productId: 'kept-stock-product',
      movementType: 'entry', quantity: 6, previousQuantity: 0,
      newQuantity: 6, reason: 'Movimiento anterior', createdAt: DateTime.utc(2026, 12, 7),
    ));
    await original.customStatement('DROP TABLE inventory_preferences');
    await original.customStatement('DROP TABLE stock_count_lines');
    await original.customStatement('DROP TABLE stock_counts');
    await original.customStatement('PRAGMA user_version = 10');
    await original.close();

    final migrated = AppDatabase.forTesting(NativeDatabase(file));
    final product = await (migrated.select(migrated.products)..where((row) => row.id.equals('kept-stock-product'))).getSingle();
    final movement = await (migrated.select(migrated.stockMovements)..where((row) => row.id.equals('kept-movement'))).getSingle();
    expect(product.stockQuantity, 6);
    expect(movement.newQuantity, 6);
    expect(await migrated.select(migrated.stockCounts).get(), isEmpty);
    expect(await migrated.select(migrated.inventoryPreferences).get(), isEmpty);
    await migrated.close();
  });
}
