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
    String timezoneId = 'local',
    String localeCode = 'es_MX',
    int quantityDecimalPlaces = 0,
    String defaultUnit = 'pza',
  }) async {
    final current = await getCurrent();
    final now = DateTime.now().toUtc();

    final nextValues = <String, String>{
      'businessName': businessName.trim(),
      'legalName': _emptyToNull(legalName) ?? '',
      'taxId': _emptyToNull(taxId)?.toUpperCase() ?? '',
      'currencyCode': currencyCode,
      'taxEnabled': taxEnabled.toString(),
      'taxRateBasisPoints': taxRateBasisPoints.toString(),
      'pricesIncludeTax': pricesIncludeTax.toString(),
      'timezoneId': timezoneId,
      'localeCode': localeCode,
      'quantityDecimalPlaces': quantityDecimalPlaces.toString(),
      'defaultUnit': defaultUnit,
    };

    await _database.transaction(() async {
      if (current != null) {
        final previousValues = <String, String>{
          'businessName': current.businessName,
          'legalName': current.legalName ?? '',
          'taxId': current.taxId ?? '',
          'currencyCode': current.currencyCode,
          'taxEnabled': current.taxEnabled.toString(),
          'taxRateBasisPoints': current.taxRateBasisPoints.toString(),
          'pricesIncludeTax': current.pricesIncludeTax.toString(),
          'timezoneId': current.timezoneId,
          'localeCode': current.localeCode,
          'quantityDecimalPlaces': current.quantityDecimalPlaces.toString(),
          'defaultUnit': current.defaultUnit,
        };

        for (final entry in nextValues.entries) {
          final previous = previousValues[entry.key] ?? '';
          if (previous != entry.value) {
            await _database.into(_database.settingsAuditLogs).insert(
              SettingsAuditLogsCompanion.insert(
                id: _uuid.v4(),
                settingKey: entry.key,
                previousValue: Value(previous),
                newValue: entry.value,
                changedAt: now,
              ),
            );
          }
        }
      }

      final companion = BusinessSettingsCompanion.insert(
        id: const Value(1),
        installationId: current == null
            ? _uuid.v4()
            : current.installationId,
        businessId: current == null ? _uuid.v4() : current.businessId,
        businessName: nextValues['businessName']!,
        legalName: Value(_emptyToNull(legalName)),
        taxId: Value(_emptyToNull(taxId)?.toUpperCase()),
        currencyCode: Value(currencyCode),
        timezoneId: Value(timezoneId),
        localeCode: Value(localeCode),
        defaultUnit: Value(defaultUnit),
        taxEnabled: Value(taxEnabled),
        taxRateBasisPoints: Value(taxRateBasisPoints),
        pricesIncludeTax: Value(pricesIncludeTax),
        quantityDecimalPlaces: Value(quantityDecimalPlaces),
        onboardingCompleted: const Value(true),
        createdAt: current?.createdAt ?? now,
        updatedAt: now,
      );

      await _database
          .into(_database.businessSettings)
          .insertOnConflictUpdate(companion);
    });
  }

  String? _emptyToNull(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}
