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
          row.barcode.like('%$term%') |
          row.sku.like('%$term%'));
    }
    query.orderBy([(row) => OrderingTerm.asc(row.name)]);
    return query.get();
  }

  Future<List<StockMovement>> listMovements({String? productId, int limit = 100}) {
    final query = database.select(database.stockMovements)
      ..orderBy([(row) => OrderingTerm.desc(row.createdAt)])
      ..limit(limit);
    if (productId != null) {
      query.where((row) => row.productId.equals(productId));
    }
    return query.get();
  }

  Future<StockMovement> registerMovement({
    required String productId,
    required StockMovementType type,
    required int quantity,
    required String reason,
    String? actorUserId,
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
      if (product == null) {
        throw const InventoryValidationException('El producto no existe o está archivado.');
      }

      final previous = product.stockQuantity;
      final next = switch (type) {
        StockMovementType.entry => previous + quantity,
        StockMovementType.exit => previous - quantity,
        StockMovementType.adjustment => quantity,
      };
      if (next < 0) {
        throw const InventoryValidationException('La salida supera la existencia disponible.');
      }

      final now = DateTime.now().toUtc();
      await (database.update(database.products)
        ..where((row) => row.id.equals(productId)))
        .write(ProductsCompanion(
          stockQuantity: Value(next),
          updatedAt: Value(now),
        ));

      final movementId = _uuid.v4();
      await database.into(database.stockMovements).insert(
        StockMovementsCompanion.insert(
          id: movementId,
          productId: productId,
          movementType: type.name,
          quantity: quantity,
          previousQuantity: previous,
          newQuantity: next,
          reason: cleanReason,
          actorUserId: Value(actorUserId),
          createdAt: now,
        ),
      );
      return (await (database.select(database.stockMovements)
        ..where((row) => row.id.equals(movementId))).getSingle());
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
}

class InventoryValidationException implements Exception {
  const InventoryValidationException(this.message);
  final String message;
}
