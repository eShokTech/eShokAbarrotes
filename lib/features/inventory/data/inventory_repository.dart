import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../data/local/app_database.dart';

enum StockMovementType {
  entry,
  exit,
  adjustment;

  String get label => switch (this) {
    entry => 'Entrada',
    exit => 'Salida',
    adjustment => 'Ajuste',
  };
}

class InventoryRepository {
  InventoryRepository(this.database);
  final AppDatabase database;
  static const _uuid = Uuid();

  Future<List<Product>> listStock({String search = ''}) {
    final query = database.select(database.products)
      ..where((row) => row.isActive.equals(true));
    final term = search.trim();
    if (term.isNotEmpty) {
      query.where((row) => row.name.like('%$term%') |
          row.barcode.like('%$term%') | row.sku.like('%$term%'));
    }
    query.orderBy([(row) => OrderingTerm.asc(row.name)]);
    return query.get();
  }

  Future<List<StockMovement>> listMovements({
    String? productId, StockMovementType? type, DateTime? from,
    DateTime? to, int limit = 500,
  }) {
    final query = database.select(database.stockMovements)
      ..orderBy([(row) => OrderingTerm.desc(row.createdAt)])
      ..limit(limit);
    if (productId != null && productId.isNotEmpty) {
      query.where((row) => row.productId.equals(productId));
    }
    if (type != null) query.where((row) => row.movementType.equals(type.name));
    if (from != null) query.where((row) => row.createdAt.isBiggerOrEqualValue(from.toUtc()));
    if (to != null) query.where((row) => row.createdAt.isSmallerOrEqualValue(to.toUtc()));
    return query.get();
  }

  Future<StockMovement> registerMovement({
    required String productId, required StockMovementType type,
    required int quantity, required String reason, String? actorUserId,
  }) async {
    final cleanReason = reason.trim();
    if (type == StockMovementType.adjustment ? quantity < 0 : quantity <= 0) {
      throw const InventoryValidationException('La cantidad debe ser válida y mayor a cero, excepto en ajustes que pueden quedar en cero.');
    }
    if (cleanReason.isEmpty || cleanReason.length > 240) {
      throw const InventoryValidationException('Escribe un motivo de hasta 240 caracteres.');
    }
    return database.transaction(() async {
      final product = await (database.select(database.products)
        ..where((row) => row.id.equals(productId) & row.isActive.equals(true)))
        .getSingleOrNull();
      if (product == null) throw const InventoryValidationException('El producto no existe o está archivado.');
      final previous = product.stockQuantity;
      final next = switch (type) {
        StockMovementType.entry => previous + quantity,
        StockMovementType.exit => previous - quantity,
        StockMovementType.adjustment => quantity,
      };
      if (next < 0) throw const InventoryValidationException('La salida supera la existencia disponible.');
      final now = DateTime.now().toUtc();
      await (database.update(database.products)..where((row) => row.id.equals(productId)))
          .write(ProductsCompanion(stockQuantity: Value(next), updatedAt: Value(now)));
      final movementId = _uuid.v4();
      await database.into(database.stockMovements).insert(StockMovementsCompanion.insert(
        id: movementId, productId: productId, movementType: type.name,
        quantity: quantity, previousQuantity: previous, newQuantity: next,
        reason: cleanReason, actorUserId: Value(actorUserId), createdAt: now,
      ));
      return (database.select(database.stockMovements)
        ..where((row) => row.id.equals(movementId))).getSingle();
    });
  }

  Future<({int products, int units, int lowStock, int outOfStock})> summary() async {
    final products = await (database.select(database.products)
      ..where((row) => row.isActive.equals(true))).get();
    return (
      products: products.length,
      units: products.fold<int>(0, (sum, product) => sum + product.stockQuantity),
      lowStock: products.where((p) => p.stockQuantity > 0 && p.stockQuantity <= p.minimumStock).length,
      outOfStock: products.where((p) => p.stockQuantity == 0).length,
    );
  }

  Future<InventoryPreference> getPreferences() async {
    final current = await database.select(database.inventoryPreferences).getSingleOrNull();
    if (current != null) return current;
    final now = DateTime.now().toUtc();
    await database.into(database.inventoryPreferences).insert(
      InventoryPreferencesCompanion.insert(updatedAt: now),
      mode: InsertMode.insertOrIgnore,
    );
    return (database.select(database.inventoryPreferences)..where((row) => row.id.equals(1))).getSingle();
  }

  Future<InventoryPreference> savePreferences({
    required bool lowStockAlertsEnabled, required bool outOfStockAlertsEnabled,
  }) async {
    final now = DateTime.now().toUtc();
    await database.into(database.inventoryPreferences).insertOnConflictUpdate(
      InventoryPreferencesCompanion.insert(
        id: const Value(1),
        lowStockAlertsEnabled: Value(lowStockAlertsEnabled),
        outOfStockAlertsEnabled: Value(outOfStockAlertsEnabled),
        updatedAt: now,
      ),
    );
    return (database.select(database.inventoryPreferences)..where((row) => row.id.equals(1))).getSingle();
  }

  Future<List<Product>> listAlerts() async {
    final preferences = await getPreferences();
    if (!preferences.lowStockAlertsEnabled && !preferences.outOfStockAlertsEnabled) return [];
    final products = await listStock();
    return products.where((product) {
      final out = product.stockQuantity == 0;
      final low = product.stockQuantity > 0 && product.stockQuantity <= product.minimumStock;
      return (out && preferences.outOfStockAlertsEnabled) || (low && preferences.lowStockAlertsEnabled);
    }).toList();
  }

  Future<StockCount> createCountSession({required String title, String? actorUserId}) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty || cleanTitle.length > 120) {
      throw const InventoryValidationException('Escribe un nombre de conteo de hasta 120 caracteres.');
    }
    return database.transaction(() async {
      final products = await listStock();
      if (products.isEmpty) throw const InventoryValidationException('Agrega productos antes de iniciar un conteo.');
      final id = _uuid.v4();
      final now = DateTime.now().toUtc();
      await database.into(database.stockCounts).insert(StockCountsCompanion.insert(
        id: id, title: cleanTitle, actorUserId: Value(actorUserId), createdAt: now,
      ));
      for (final product in products) {
        await database.into(database.stockCountLines).insert(StockCountLinesCompanion.insert(
          id: _uuid.v4(), countId: id, productId: product.id,
          expectedQuantity: product.stockQuantity, createdAt: now, updatedAt: now,
        ));
      }
      return (database.select(database.stockCounts)..where((row) => row.id.equals(id))).getSingle();
    });
  }

  Future<List<StockCount>> listCountSessions() => (database.select(database.stockCounts)
    ..orderBy([(row) => OrderingTerm.desc(row.createdAt)])).get();

  Future<List<({StockCountLine line, Product product})>> getCountLines(String countId) async {
    final query = database.select(database.stockCountLines).join([
      innerJoin(database.products, database.products.id.equalsExp(database.stockCountLines.productId)),
    ])..where(database.stockCountLines.countId.equals(countId));
    final rows = await query.get();
    return rows.map((row) => (
      line: row.readTable(database.stockCountLines),
      product: row.readTable(database.products),
    )).toList();
  }

  Future<void> completeCountSession({
    required String countId, required Map<String, int> countedQuantities,
    String? actorUserId,
  }) async {
    await database.transaction(() async {
      final count = await (database.select(database.stockCounts)
        ..where((row) => row.id.equals(countId))).getSingleOrNull();
      if (count == null || count.status != 'open') {
        throw const InventoryValidationException('El conteo no existe o ya fue cerrado.');
      }
      final lines = await (database.select(database.stockCountLines)
        ..where((row) => row.countId.equals(countId))).get();
      if (lines.isEmpty || countedQuantities.length != lines.length) {
        throw const InventoryValidationException('Captura la existencia de todos los productos del conteo.');
      }
      final productIds = lines.map((line) => line.productId).toSet();
      if (!productIds.containsAll(countedQuantities.keys)) {
        throw const InventoryValidationException('El conteo contiene productos ajenos a esta sesión.');
      }
      for (final line in lines) {
        final counted = countedQuantities[line.productId];
        if (counted == null || counted < 0) {
          throw const InventoryValidationException('Todas las existencias contadas deben ser cero o mayores.');
        }
      }
      final now = DateTime.now().toUtc();
      for (final line in lines) {
        final counted = countedQuantities[line.productId]!;
        final product = await (database.select(database.products)
          ..where((row) => row.id.equals(line.productId))).getSingleOrNull();
        if (product == null) throw const InventoryValidationException('Un producto del conteo ya no existe.');
        final previous = product.stockQuantity;
        if (previous != counted) {
          await (database.update(database.products)..where((row) => row.id.equals(product.id)))
              .write(ProductsCompanion(stockQuantity: Value(counted), updatedAt: Value(now)));
          await database.into(database.stockMovements).insert(StockMovementsCompanion.insert(
            id: _uuid.v4(), productId: product.id,
            movementType: StockMovementType.adjustment.name,
            quantity: counted, previousQuantity: previous, newQuantity: counted,
            reason: 'Conteo: ' + count.title,
            actorUserId: Value(actorUserId ?? count.actorUserId), createdAt: now,
          ));
        }
        await (database.update(database.stockCountLines)..where((row) => row.id.equals(line.id)))
            .write(StockCountLinesCompanion(countedQuantity: Value(counted), updatedAt: Value(now)));
      }
      await (database.update(database.stockCounts)..where((row) => row.id.equals(countId)))
          .write(StockCountsCompanion(status: const Value('completed'), completedAt: Value(now)));
    });
  }
}

class InventoryValidationException implements Exception {
  const InventoryValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}
