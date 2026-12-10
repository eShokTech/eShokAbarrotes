import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../data/local/app_database.dart';

class SupplierRepository {
  SupplierRepository(this.database);
  final AppDatabase database;
  static const _uuid = Uuid();

  Future<List<Supplier>> list({bool includeInactive = false}) {
    final query = database.select(database.suppliers)
      ..where((row) => includeInactive ? const Constant(true) : row.isActive.equals(true))
      ..orderBy([(row) => OrderingTerm.asc(row.name)]);
    return query.get();
  }

  Future<Supplier> save({String? id, required String name, String? phone, String? notes}) async {
    final cleanName = name.trim();
    final cleanPhone = _clean(phone);
    final cleanNotes = _clean(notes);
    if (cleanName.isEmpty || cleanName.length > 120) {
      throw const SupplierValidationException('El nombre debe tener entre 1 y 120 caracteres.');
    }
    if (cleanPhone != null && cleanPhone.length > 40) {
      throw const SupplierValidationException('El teléfono no puede superar 40 caracteres.');
    }
    if (cleanNotes != null && cleanNotes.length > 500) {
      throw const SupplierValidationException('Las notas no pueden superar 500 caracteres.');
    }
    final now = DateTime.now().toUtc();
    final currentId = id ?? _uuid.v4();
    if (id == null) {
      await database.into(database.suppliers).insert(SuppliersCompanion.insert(
        id: currentId, name: cleanName, phone: Value(cleanPhone),
        notes: Value(cleanNotes), createdAt: now, updatedAt: now,
      ));
    } else {
      await (database.update(database.suppliers)..where((row) => row.id.equals(id))).write(
        SuppliersCompanion(name: Value(cleanName), phone: Value(cleanPhone),
          notes: Value(cleanNotes), updatedAt: Value(now)),
      );
    }
    return (database.select(database.suppliers)..where((row) => row.id.equals(currentId))).getSingle();
  }

  Future<void> setActive(String id, bool active) async {
    await (database.update(database.suppliers)..where((row) => row.id.equals(id))).write(
      SuppliersCompanion(isActive: Value(active), updatedAt: Value(DateTime.now().toUtc())),
    );
  }

  static String? _clean(String? value) {
    final result = value?.trim();
    return result == null || result.isEmpty ? null : result;
  }
}

class SupplierValidationException implements Exception {
  const SupplierValidationException(this.message);
  final String message;
}
