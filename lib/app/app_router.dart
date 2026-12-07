import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/logging/app_logger.dart';
import '../data/local/app_database_provider.dart';
import '../features/bootstrap/presentation/business_settings_screen.dart';
import '../features/bootstrap/presentation/business_setup_screen.dart';
import '../features/cash/cash_screen.dart';
import '../features/home/home_screen.dart';
import '../features/inventory/inventory_screen.dart';
import '../features/updates/presentation/update_center_screen.dart';
import '../shared/navigation/main_shell.dart';
import '../shared/widgets/app_error_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) async {
      final settings = await database.select(database.businessSettings).getSingleOrNull();
      final setupPath = state.matchedLocation == '/configuracion-inicial';

      if (settings == null || !settings.onboardingCompleted) {
        return setupPath ? null : '/configuracion-inicial';
      }

      return setupPath ? '/' : null;
    },
    routes: [
      GoRoute(
        path: '/configuracion-inicial',
        builder: (context, state) => const BusinessSetupScreen(),
      ),
      GoRoute(
        path: '/configuracion',
        builder: (context, state) => const BusinessSettingsScreen(),
      ),
      GoRoute(
        path: '/actualizaciones',
        builder: (context, state) => const UpdateCenterScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/caja',
                builder: (context, state) => const CashScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/inventario',
                builder: (context, state) => const InventoryScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) {
      final error = state.error;
      if (error != null) {
        AppLogger.error('navegacion', error, StackTrace.current);
      }
      return const AppErrorScreen();
    },
  );

  ref.onDispose(router.dispose);
  return router;
});
