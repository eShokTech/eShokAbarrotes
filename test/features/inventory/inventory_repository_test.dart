import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:eshok_abarrotes/data/local/app_database.dart';
import 'package:eshok_abarrotes/features/inventory/data/inventory_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late InventoryRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = InventoryRepository(database);
    await database.into(database.products).insert(
      ProductsCompanion.insert(
        id: 'product-1',
        name: 'Arroz 1 kg',
        priceCents: 2500,
        minimumStock: const Value(3),
        createdAt: DateTime.utc(2026, 12, 7),
        updatedAt: DateTime.utc(2026, 12, 7),
      ),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('registra entrada y actualiza existencia dentro de una transacción', () async {
    final movement = await repository.registerMovement(
      productId: 'product-1',
      type: StockMovementType.entry,
      quantity: 10,
      reason: 'Compra inicial',
      actorUserId: 'admin-1',
    );

    final product = await (database.select(database.products)
      ..where((row) => row.id.equals('product-1'))).getSingle();

    expect(product.stockQuantity, 10);
    expect(movement.previousQuantity, 0);
    expect(movement.newQuantity, 10);
    expect(movement.movementType, 'entry');
    expect(movement.actorUserId, 'admin-1');
  });

  test('registra salida y no permite existencia negativa', () async {
    await repository.registerMovement(
      productId: 'product-1',
      type: StockMovementType.entry,
      quantity: 5,
      reason: 'Carga inicial',
    );
    await repository.registerMovement(
      productId: 'product-1',
      type: StockMovementType.exit,
      quantity: 2,
      reason: 'Merma',
    );

    final product = await (database.select(database.products)
      ..where((row) => row.id.equals('product-1'))).getSingle();
    expect(product.stockQuantity, 3);

    await expectLater(
      repository.registerMovement(
        productId: 'product-1',
        type: StockMovementType.exit,
        quantity: 4,
        reason: 'Salida excesiva',
      ),
      throwsA(isA<InventoryValidationException>()),
    );
    final unchanged = await (database.select(database.products)
      ..where((row) => row.id.equals('product-1'))).getSingle();
    expect(unchanged.stockQuantity, 3);
    expect(await database.select(database.stockMovements).get(), hasLength(2));
  });

  test('ajuste establece la cantidad contada y conserva historial', () async {
    await repository.registerMovement(
      productId: 'product-1',
      type: StockMovementType.entry,
      quantity: 12,
      reason: 'Carga inicial',
    );
    final adjustment = await repository.registerMovement(
      productId: 'product-1',
      type: StockMovementType.adjustment,
      quantity: 9,
      reason: 'Conteo físico',
    );

    expect(adjustment.previousQuantity, 12);
    expect(adjustment.newQuantity, 9);
    final product = await (database.select(database.products)
      ..where((row) => row.id.equals('product-1'))).getSingle();
    expect(product.stockQuantity, 9);
    expect(await repository.listMovements(), hasLength(2));
  });

  test('rechaza cantidades cero, motivos vacíos y productos archivados', () async {
    await expectLater(
      repository.registerMovement(
        productId: 'product-1',
        type: StockMovementType.entry,
        quantity: 0,
        reason: 'Compra',
      ),
      throwsA(isA<InventoryValidationException>()),
    );
    await expectLater(
      repository.registerMovement(
        productId: 'product-1',
        type: StockMovementType.entry,
        quantity: 1,
        reason: ' ',
      ),
      throwsA(isA<InventoryValidationException>()),
    );
    await (database.update(database.products)
      ..where((row) => row.id.equals('product-1')))
      .write(const ProductsCompanion(isActive: Value(false)));
    await expectLater(
      repository.registerMovement(
        productId: 'product-1',
        type: StockMovementType.entry,
        quantity: 1,
        reason: 'Compra',
      ),
      throwsA(isA<InventoryValidationException>()),
    );
  });

  test('resume productos, unidades, stock bajo y agotados', () async {
    await repository.registerMovement(
      productId: 'product-1',
      type: StockMovementType.entry,
      quantity: 2,
      reason: 'Carga',
    );
    final summary = await repository.summary();
    expect(summary.products, 1);
    expect(summary.units, 2);
    expect(summary.lowStock, 1);
    expect(summary.outOfStock, 0);
  });
  test('permite ajustar a cero cuando el conteo físico no encuentra unidades', () async {
    await repository.registerMovement(
      productId: 'product-1',
      type: StockMovementType.entry,
      quantity: 7,
      reason: 'Carga inicial',
    );
    final movement = await repository.registerMovement(
      productId: 'product-1',
      type: StockMovementType.adjustment,
      quantity: 0,
      reason: 'Conteo físico: anaquel vacío',
    );
    expect(movement.previousQuantity, 7);
    expect(movement.newQuantity, 0);
    final product = await (database.select(database.products)
      ..where((row) => row.id.equals('product-1'))).getSingle();
    expect(product.stockQuantity, 0);
  });

  test('filtra el historial por tipo, producto y fechas', () async {
    await repository.registerMovement(productId: 'product-1', type: StockMovementType.entry, quantity: 8, reason: 'Compra');
    await repository.registerMovement(productId: 'product-1', type: StockMovementType.exit, quantity: 2, reason: 'Merma');
    final entries = await repository.listMovements(type: StockMovementType.entry);
    expect(entries, hasLength(1));
    expect(entries.single.quantity, 8);
    expect(await repository.listMovements(from: DateTime.utc(2030)), isEmpty);
  });

  test('guarda preferencias de alertas y detecta stock bajo y agotado', () async {
    await repository.registerMovement(productId: 'product-1', type: StockMovementType.entry, quantity: 2, reason: 'Carga');
    final preferences = await repository.getPreferences();
    expect(preferences.lowStockAlertsEnabled, isTrue);
    expect(preferences.outOfStockAlertsEnabled, isTrue);
    final concurrentReads = await Future.wait([
      repository.getPreferences(),
      repository.getPreferences(),
      repository.getPreferences(),
    ]);
    expect(concurrentReads, hasLength(3));
    expect(await database.select(database.inventoryPreferences).get(), hasLength(1));
    expect(await repository.listAlerts(), hasLength(1));
    await repository.savePreferences(lowStockAlertsEnabled: false, outOfStockAlertsEnabled: true);
    expect(await repository.listAlerts(), isEmpty);
  });

  test('crea conteo por lote y aplica diferencias con movimientos auditables', () async {
    await database.into(database.products).insert(ProductsCompanion.insert(
      id: 'product-2', name: 'Leche 1 L', priceCents: 2800,
      createdAt: DateTime.utc(2026, 12, 7), updatedAt: DateTime.utc(2026, 12, 7),
    ));
    await repository.registerMovement(productId: 'product-1', type: StockMovementType.entry, quantity: 10, reason: 'Carga inicial');
    final count = await repository.createCountSession(title: 'Conteo general', actorUserId: 'admin-1');
    final lines = await repository.getCountLines(count.id);
    expect(lines, hasLength(2));
    await repository.completeCountSession(countId: count.id, countedQuantities: {'product-1': 7, 'product-2': 0}, actorUserId: 'admin-1');
    final product = await (database.select(database.products)..where((row) => row.id.equals('product-1'))).getSingle();
    expect(product.stockQuantity, 7);
    final movements = await repository.listMovements();
    expect(movements.where((m) => m.reason == 'Conteo: Conteo general'), hasLength(1));
    expect((await repository.listCountSessions()).single.status, 'completed');
    await expectLater(repository.completeCountSession(countId: count.id, countedQuantities: {'product-1': 7, 'product-2': 0}), throwsA(isA<InventoryValidationException>()));
  });

  test('conteo por lote exige capturar todos los productos y revierte cambios parciales', () async {
    await database.into(database.products).insert(ProductsCompanion.insert(
      id: 'product-2', name: 'Leche 1 L', priceCents: 2800,
      createdAt: DateTime.utc(2026, 12, 7), updatedAt: DateTime.utc(2026, 12, 7),
    ));
    await repository.registerMovement(productId: 'product-1', type: StockMovementType.entry, quantity: 4, reason: 'Carga');
    final count = await repository.createCountSession(title: 'Conteo parcial');
    await expectLater(repository.completeCountSession(countId: count.id, countedQuantities: {'product-1': 1}), throwsA(isA<InventoryValidationException>()));
    final unchanged = await (database.select(database.products)..where((row) => row.id.equals('product-1'))).getSingle();
    expect(unchanged.stockQuantity, 4);
    expect(await repository.listMovements(), hasLength(1));
  });
}
