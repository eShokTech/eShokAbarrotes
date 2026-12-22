import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../data/local/app_database.dart';

class ProductRepository {
  ProductRepository(this.database);

  final AppDatabase database;
  static const _uuid = Uuid();

  Future<List<Product>> list({String search = '', bool includeInactive = false}) {
    final query = database.select(database.products)
      ..where((row) => includeInactive ? const Constant(true) : row.isActive.equals(true));
    final term = search.trim();
    if (term.isNotEmpty) {
      final pattern = '%$term%';
      query.where((row) =>
          row.name.like(pattern) |
          row.category.like(pattern) |
          row.barcode.like(pattern) |
          row.sku.like(pattern));
    }
    query.orderBy([(row) => OrderingTerm.asc(row.name)]);
    return query.get();
  }

  Future<Product?> findById(String id) =>
      (database.select(database.products)..where((row) => row.id.equals(id))).getSingleOrNull();

  Future<Product?> findByBarcode(String barcode) =>
      (database.select(database.products)
            ..where((row) => row.barcode.equals(barcode.trim()) & row.isActive.equals(true)))
          .getSingleOrNull();

  Future<Product> save({
    String? id,
    required String name,
    required String category,
    String? description,
    String? barcode,
    String? sku,
    required int costCents,
    required int priceCents,
    required String unit,
    required int minimumStock,
    String? supplierId,
  }) async {
    final cleanName = name.trim();
    final cleanCategory = category.trim();
    final cleanDescription = description?.trim();
    final cleanBarcode = _cleanOptional(barcode);
    final cleanSku = _cleanOptional(sku)?.toUpperCase();
    final cleanUnit = unit.trim();

    if (cleanName.isEmpty || cleanName.length > 160) {
      throw const ProductValidationException('El nombre debe tener entre 1 y 160 caracteres.');
    }
    if (cleanCategory.isEmpty || cleanCategory.length > 80) {
      throw const ProductValidationException('Escribe una categoría válida.');
    }
    if (cleanUnit.isEmpty || cleanUnit.length > 16) {
      throw const ProductValidationException('Selecciona una unidad válida.');
    }
    if (costCents < 0 || priceCents <= 0) {
      throw const ProductValidationException('El costo no puede ser negativo y el precio debe ser mayor a cero.');
    }
    if (minimumStock < 0) {
      throw const ProductValidationException('La existencia mínima no puede ser negativa.');
    }
    if (cleanDescription != null && cleanDescription.length > 500) {
      throw const ProductValidationException('La descripción no puede superar 500 caracteres.');
    }

    if (supplierId != null) {
      final supplier = await (database.select(database.suppliers)
            ..where((row) => row.id.equals(supplierId)))
          .getSingleOrNull();
      if (supplier == null) {
        throw const ProductValidationException(
          'El proveedor seleccionado ya no está disponible.',
        );
      }
    }

    final currentId = id ?? _uuid.v4();
    if (cleanBarcode != null) {
      final duplicate = await (database.select(database.products)
            ..where((row) => row.barcode.equals(cleanBarcode)))
          .getSingleOrNull();
      if (duplicate != null && duplicate.id != currentId) {
        throw const ProductValidationException('Ese código de barras ya está asignado a otro producto.');
      }
    }
    if (cleanSku != null) {
      final duplicate = await (database.select(database.products)
            ..where((row) => row.sku.equals(cleanSku)))
          .getSingleOrNull();
      if (duplicate != null && duplicate.id != currentId) {
        throw const ProductValidationException('Ese SKU ya está asignado a otro producto.');
      }
    }

    final now = DateTime.now().toUtc();
    if (id == null) {
      await database.into(database.products).insert(ProductsCompanion.insert(
        id: currentId,
        name: cleanName,
        supplierId: Value(supplierId),
        barcode: Value(cleanBarcode),
        sku: Value(cleanSku),
        category: Value(cleanCategory),
        description: Value(cleanDescription),
        costCents: Value(costCents),
        unit: Value(cleanUnit),
        minimumStock: Value(minimumStock),
        priceCents: priceCents,
        createdAt: now,
        updatedAt: now,
      ));
    } else {
      final existing = await findById(id);
      if (existing == null) {
        throw const ProductValidationException('El producto ya no existe.');
      }
      await (database.update(database.products)..where((row) => row.id.equals(id))).write(
        ProductsCompanion(
          name: Value(cleanName),
          supplierId: Value(supplierId),
          barcode: Value(cleanBarcode),
          sku: Value(cleanSku),
          category: Value(cleanCategory),
          description: Value(cleanDescription),
          costCents: Value(costCents),
          unit: Value(cleanUnit),
          minimumStock: Value(minimumStock),
          priceCents: Value(priceCents),
          updatedAt: Value(now),
        ),
      );
    }
    return (await findById(currentId))!;
  }

  Future<void> setActive(String id, bool active) async {
    final product = await findById(id);
    if (product == null) {
      throw const ProductValidationException('El producto ya no existe.');
    }
    await (database.update(database.products)..where((row) => row.id.equals(id))).write(
      ProductsCompanion(
        isActive: Value(active),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  static String? _cleanOptional(String? value) {
    final clean = value?.trim();
    return clean == null || clean.isEmpty ? null : clean;
  }

  static int? parseMoneyToCents(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(normalized)) {
      return null;
    }
    final parts = normalized.split('.');
    final whole = int.tryParse(parts.first);
    if (whole == null) return null;
    final fraction = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
    return whole * 100 + fraction;
  }
}

class ProductValidationException implements Exception {
  const ProductValidationException(this.message);
  final String message;
}
