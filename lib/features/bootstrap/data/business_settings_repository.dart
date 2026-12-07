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
    String updateChannel = 'development',
  }) async {
    final name = businessName.trim();
    if (name.isEmpty || name.length > 120) {
      throw ArgumentError.value(businessName, 'businessName');
    }
    if (!{'MXN', 'USD'}.contains(currencyCode)) {
      throw ArgumentError.value(currencyCode, 'currencyCode');
    }
    if (!{'es_MX', 'en_US'}.contains(localeCode)) {
      throw ArgumentError.value(localeCode, 'localeCode');
    }
    if (!{
      'local',
      'America/Matamoros',
      'America/Mexico_City',
      'America/Cancun',
      'America/Tijuana',
    }.contains(timezoneId)) {
      throw ArgumentError.value(timezoneId, 'timezoneId');
    }
    if (![0, 2, 3].contains(quantityDecimalPlaces)) {
      throw ArgumentError.value(quantityDecimalPlaces, 'quantityDecimalPlaces');
    }
    if (!{'pza', 'kg', 'g', 'l', 'ml', 'caja'}.contains(defaultUnit)) {
      throw ArgumentError.value(defaultUnit, 'defaultUnit');
    }
    if (!{'stable', 'beta', 'development'}.contains(updateChannel)) {
      throw ArgumentError.value(updateChannel, 'updateChannel');
    }
    if (taxRateBasisPoints < 0 || taxRateBasisPoints > 10000) {
      throw ArgumentError.value(taxRateBasisPoints, 'taxRateBasisPoints');
    }

    final now = DateTime.now().toUtc();
    final normalizedLegalName = _emptyToNull(legalName);
    final normalizedTaxId = _emptyToNull(taxId)?.toUpperCase();

    await _database.transaction(() async {
      final current = await getCurrent();
      final nextValues = <String, String>{
        'businessName': name,
        'legalName': normalizedLegalName ?? '',
        'taxId': normalizedTaxId ?? '',
        'currencyCode': currencyCode,
        'taxEnabled': taxEnabled.toString(),
        'taxRateBasisPoints': (taxEnabled ? taxRateBasisPoints : 0).toString(),
        'pricesIncludeTax': pricesIncludeTax.toString(),
        'timezoneId': timezoneId,
        'localeCode': localeCode,
        'quantityDecimalPlaces': quantityDecimalPlaces.toString(),
        'defaultUnit': defaultUnit,
        'updateChannel': updateChannel,
      };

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
          'updateChannel': current.updateChannel,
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

      await _database.into(_database.businessSettings).insertOnConflictUpdate(
        BusinessSettingsCompanion.insert(
          id: const Value(1),
          installationId: current == null ? _uuid.v4() : current.installationId,
          businessId: current == null ? _uuid.v4() : current.businessId,
          businessName: name,
          legalName: Value(normalizedLegalName),
          taxId: Value(normalizedTaxId),
          currencyCode: Value(currencyCode),
          timezoneId: Value(timezoneId),
          localeCode: Value(localeCode),
          defaultUnit: Value(defaultUnit),
          taxEnabled: Value(taxEnabled),
          taxRateBasisPoints: Value(taxEnabled ? taxRateBasisPoints : 0),
          pricesIncludeTax: Value(pricesIncludeTax),
          quantityDecimalPlaces: Value(quantityDecimalPlaces),
          updateChannel: Value(updateChannel),
          appManagerStatus: Value(current?.appManagerStatus ?? 'not_linked'),
          appManagerInstanceId: Value(current?.appManagerInstanceId),
          appManagerLinkedAt: Value(current?.appManagerLinkedAt),
          onboardingCompleted: const Value(true),
          createdAt: current?.createdAt ?? now,
          updatedAt: now,
        ),
      );
    });
  }

  /// Reinicia solo la configuración y vuelve a abrir el asistente.
  /// Conserva datos operativos, auditoría e identificadores.
  Future<void> resetToSetup() async {
    final now = DateTime.now().toUtc();
    await _database.transaction(() async {
      final current = await getCurrent();
      if (current == null) return;

      const defaults = <String, String>{
        'businessName': 'Mi tienda',
        'legalName': '',
        'taxId': '',
        'currencyCode': 'MXN',
        'taxEnabled': 'false',
        'taxRateBasisPoints': '0',
        'pricesIncludeTax': 'true',
        'timezoneId': 'local',
        'localeCode': 'es_MX',
        'quantityDecimalPlaces': '0',
        'defaultUnit': 'pza',
        'updateChannel': 'development',
      };
      final previous = <String, String>{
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
        'updateChannel': current.updateChannel,
      };
      for (final entry in defaults.entries) {
        if (previous[entry.key] != entry.value) {
          await _database.into(_database.settingsAuditLogs).insert(
            SettingsAuditLogsCompanion.insert(
              id: _uuid.v4(),
              settingKey: entry.key,
              previousValue: Value(previous[entry.key] ?? ''),
              newValue: entry.value,
              changedAt: now,
            ),
          );
        }
      }

      await (_database.update(_database.businessSettings)
            ..where((row) => row.id.equals(1)))
          .write(
        BusinessSettingsCompanion(
          businessName: const Value('Mi tienda'),
          legalName: const Value(null),
          taxId: const Value(null),
          currencyCode: const Value('MXN'),
          timezoneId: const Value('local'),
          localeCode: const Value('es_MX'),
          defaultUnit: const Value('pza'),
          taxEnabled: const Value(false),
          taxRateBasisPoints: const Value(0),
          pricesIncludeTax: const Value(true),
          quantityDecimalPlaces: const Value(0),
          updateChannel: const Value('development'),
          onboardingCompleted: const Value(false),
          updatedAt: Value(now),
        ),
      );
    });
  }

  String? _emptyToNull(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}
