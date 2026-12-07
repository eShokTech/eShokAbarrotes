import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/app_database_provider.dart';

class AppStartupState {
  const AppStartupState({
    required this.businessConfigured,
    required this.hasUsers,
  });

  final bool businessConfigured;
  final bool hasUsers;
}

final appStartupStateProvider = FutureProvider<AppStartupState>((ref) async {
  final database = ref.watch(appDatabaseProvider);
  final settings = await database.select(database.businessSettings).getSingleOrNull();
  final firstUser = await (database.select(database.appUsers)..limit(1)).getSingleOrNull();

  return AppStartupState(
    businessConfigured: settings != null && settings.onboardingCompleted,
    hasUsers: firstUser != null,
  );
});
