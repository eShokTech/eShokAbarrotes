import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class Suppliers extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get phone => text().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Products extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 160)();
  TextColumn get supplierId => text().nullable().references(Suppliers, #id)();
  TextColumn get barcode => text().nullable()();
  TextColumn get sku => text().nullable()();
  TextColumn get category => text().withDefault(const Constant('General'))();
  TextColumn get description => text().nullable()();
  IntColumn get costCents => integer().withDefault(const Constant(0))();
  TextColumn get unit => text().withDefault(const Constant('pza'))();
  IntColumn get minimumStock => integer().withDefault(const Constant(0))();
  IntColumn get priceCents => integer()();
  IntColumn get stockQuantity => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {barcode},
    {sku},
  ];
}

class Sales extends Table {
  TextColumn get id => text()();
  TextColumn get saleType => text()();
  IntColumn get subtotalCents => integer()();
  IntColumn get totalCents => integer()();
  TextColumn get status => text().withDefault(const Constant('completed'))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class SaleLines extends Table {
  TextColumn get id => text()();
  TextColumn get saleId => text()();
  TextColumn get productId => text().nullable()();
  TextColumn get description => text()();
  IntColumn get quantity => integer()();
  IntColumn get unitPriceCents => integer()();
  IntColumn get lineTotalCents => integer()();
  BoolColumn get tracksInventory => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class StockMovements extends Table {
  TextColumn get id => text()();
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get movementType => text()();
  IntColumn get quantity => integer()();
  IntColumn get previousQuantity => integer()();
  IntColumn get newQuantity => integer()();
  TextColumn get reason => text().withLength(min: 1, max: 240)();
  TextColumn get actorUserId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class StockCounts extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 1, max: 120)();
  TextColumn get status => text().withDefault(const Constant('open'))();
  TextColumn get actorUserId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

class StockCountLines extends Table {
  TextColumn get id => text()();
  TextColumn get countId => text().references(StockCounts, #id)();
  TextColumn get productId => text().references(Products, #id)();
  IntColumn get expectedQuantity => integer()();
  IntColumn get countedQuantity => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

class InventoryPreferences extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  BoolColumn get lowStockAlertsEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get outOfStockAlertsEnabled => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

class BusinessSettings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get installationId => text().withLength(min: 36, max: 36)();
  TextColumn get businessId => text().withLength(min: 36, max: 36)();
  TextColumn get businessName => text().withLength(min: 1, max: 120)();
  TextColumn get legalName => text().nullable()();
  TextColumn get taxId => text().nullable()();
  TextColumn get currencyCode =>
      text().withLength(min: 3, max: 3).withDefault(const Constant('MXN'))();
  TextColumn get timezoneId =>
      text().withDefault(const Constant('local'))();
  TextColumn get localeCode =>
      text().withDefault(const Constant('es_MX'))();
  TextColumn get defaultUnit =>
      text().withDefault(const Constant('pza'))();
  BoolColumn get taxEnabled =>
      boolean().withDefault(const Constant(false))();
  IntColumn get taxRateBasisPoints =>
      integer().withDefault(const Constant(0))();
  BoolColumn get pricesIncludeTax =>
      boolean().withDefault(const Constant(true))();
  IntColumn get quantityDecimalPlaces =>
      integer().withDefault(const Constant(0))();
  TextColumn get updateChannel =>
      text().withDefault(const Constant('development'))();
  TextColumn get appManagerStatus =>
      text().withDefault(const Constant('not_linked'))();
  TextColumn get appManagerInstanceId => text().nullable()();
  DateTimeColumn get appManagerLinkedAt => dateTime().nullable()();
  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class AppUsers extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text()();
  TextColumn get username => text()();
  TextColumn get pinSalt => text()();
  TextColumn get pinHash => text()();
  TextColumn get role => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get biometricEnabled => boolean().withDefault(const Constant(false))();
  IntColumn get failedAttempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get lockedUntil => dateTime().nullable()();
  DateTimeColumn get lastLoginAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column<Object>> get primaryKey => {id};
  @override
  List<Set<Column<Object>>> get uniqueKeys => [{username}];
}
class UserAuditLogs extends Table {
  TextColumn get id => text()();
  TextColumn get actorUserId => text().nullable()();
  TextColumn get targetUserId => text().nullable()();
  TextColumn get action => text()();
  TextColumn get details => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  @override
  Set<Column<Object>> get primaryKey => {id};
}
class SettingsAuditLogs extends Table {
  TextColumn get id => text()();
  TextColumn get settingKey => text()();
  TextColumn get previousValue => text().nullable()();
  TextColumn get newValue => text()();
  DateTimeColumn get changedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [Suppliers, Products, Sales, SaleLines, BusinessSettings, SettingsAuditLogs, AppUsers, UserAuditLogs, StockMovements, StockCounts, StockCountLines, InventoryPreferences],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Constructor para pruebas con una base aislada.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 12;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        // La tabla se crea con el esquema actual, incluidas las columnas
        // regionales y de App Manager. No deben agregarse dos veces.
        await migrator.createTable(businessSettings);
      } else if (from < 3) {
        await migrator.addColumn(businessSettings, businessSettings.localeCode);
        await migrator.addColumn(businessSettings, businessSettings.defaultUnit);
      }
      if (from < 3) {
        await migrator.createTable(settingsAuditLogs);
      }
      if (from < 5) {
        await migrator.createTable(appUsers);
        await migrator.createTable(userAuditLogs);
      }
      if (from >= 5 && from < 6) {
        await customStatement("CREATE TABLE app_users_v6 (id TEXT NOT NULL PRIMARY KEY, display_name TEXT NOT NULL, username TEXT NOT NULL UNIQUE, pin_salt TEXT NOT NULL, pin_hash TEXT NOT NULL, role TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1, biometric_enabled INTEGER NOT NULL DEFAULT 0, failed_attempts INTEGER NOT NULL DEFAULT 0, locked_until INTEGER, last_login_at INTEGER, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)");
        await customStatement("INSERT INTO app_users_v6 (id, display_name, username, pin_salt, pin_hash, role, is_active, biometric_enabled, failed_attempts, locked_until, last_login_at, created_at, updated_at) SELECT id, display_name, username, pin_salt, pin_hash, role, is_active, biometric_enabled, failed_attempts, locked_until, last_login_at, created_at, updated_at FROM app_users");
        await customStatement('DROP TABLE app_users');
        await customStatement('ALTER TABLE app_users_v6 RENAME TO app_users');
      }
      if (from < 7) {
        await migrator.addColumn(products, products.category);
        await migrator.addColumn(products, products.description);
        await migrator.addColumn(products, products.costCents);
        await migrator.addColumn(products, products.unit);
        await migrator.addColumn(products, products.minimumStock);
      }
      if (from < 8) {
        // Migra el antiguo rol interno owner al único rol principal visible: Administrador.
        await customStatement("UPDATE app_users SET role = 'administrator' WHERE role = 'owner'");
      }
      if (from >= 2 && from < 4) {
        await migrator.addColumn(businessSettings, businessSettings.appManagerStatus);
        await migrator.addColumn(businessSettings, businessSettings.appManagerInstanceId);
        await migrator.addColumn(businessSettings, businessSettings.appManagerLinkedAt);
      }
      if (from < 10) {
        await migrator.createTable(stockMovements);
      }
      if (from < 11) {
        await migrator.createTable(stockCounts);
        await migrator.createTable(stockCountLines);
        await migrator.createTable(inventoryPreferences);
      }
      if (from < 12) {\n        await migrator.createTable(suppliers);\n        await migrator.addColumn(products, products.supplierId);\n      }\n      if (from < 9) {
        // Stable todavía no publica versiones. Las instalaciones antiguas
        // conservaban ese valor predeterminado aunque el canal de desarrollo
        // ya era el único canal distribuido.
        await customStatement(
          "UPDATE business_settings SET update_channel = 'development' WHERE update_channel = 'stable'",
        );
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

QueryExecutor _openConnection() {
  return driftDatabase(name: 'eshok_abarrotes');
}
