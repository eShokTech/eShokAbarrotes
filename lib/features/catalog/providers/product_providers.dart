import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/app_database_provider.dart';
import '../data/product_repository.dart';

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepository(ref.watch(appDatabaseProvider)),
);
