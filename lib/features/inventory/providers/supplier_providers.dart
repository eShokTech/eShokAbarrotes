import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/app_database_provider.dart';
import '../data/supplier_repository.dart';

final supplierRepositoryProvider = Provider<SupplierRepository>(
  (ref) => SupplierRepository(ref.watch(appDatabaseProvider)),
);

final activeSuppliersProvider = FutureProvider((ref) =>
  ref.watch(supplierRepositoryProvider).list());
