import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../data/local/app_database.dart';

class BusinessSettingsRepository {
  BusinessSettingsRepository(this._database);

  final AppDatabase _database;
  static const _uuid = Uuid();

  Future<BusinessSetting?> getCurrent() {
    return (_database.select(_database.businessSettings)
          ..where((row) => row.id.equals(1)))
        .getSingleOrNull();
  }

  Future<void> save({
    required String businessName,
    String? legalName,
    String? taxId,
    required String currencyCode,
    required bool taxEnabled,
    required int taxRateBasisPoints,
    required bool pricesIncludeTax,
  }) async {
    final current = await getCurrent();
    final now = DateTime.now().toUtc();

    final companion = BusinessSettingsCompanion.insert(
      id: const Value(1),
      installationId: current == null
          ? _uuid.v4()
          : current.installationId,
      businessId: current == null ? _uuid.v4() : current.businessId,
      businessName: businessName.trim(),
      legalName: Value(_emptyToNull(legalName)),
      taxId: Value(_emptyToNull(taxId)?.toUpperCase()),
      currencyCode: Value(currencyCode),
      taxEnabled: Value(taxEnabled),
      taxRateBasisPoints: Value(taxRateBasisPoints),
      pricesIncludeTax: Value(pricesIncludeTax),
      onboardingCompleted: const Value(true),
      createdAt: current?.createdAt ?? now,
      updatedAt: now,
    );

    await _database
        .into(_database.businessSettings)
        .insertOnConflictUpdate(companion);
  }

  String? _emptyToNull(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}
