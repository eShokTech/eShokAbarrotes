import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/app_database_provider.dart';
import '../data/business_settings_repository.dart';

final businessSettingsRepositoryProvider =
    Provider<BusinessSettingsRepository>((ref) {
      return BusinessSettingsRepository(ref.watch(appDatabaseProvider));
    });

final currentBusinessSettingsProvider = FutureProvider((ref) {
  return ref.watch(businessSettingsRepositoryProvider).getCurrent();
});
