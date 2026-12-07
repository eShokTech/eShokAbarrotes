import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/app_database_provider.dart';
import '../data/inventory_repository.dart';

final inventoryRepositoryProvider = Provider<InventoryRepository>(
  (ref) => InventoryRepository(ref.watch(appDatabaseProvider)),
);
