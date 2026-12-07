import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/logging/app_logger.dart';
import 'app_startup_state.dart';
import '../data/local/app_database.dart';
import '../data/local/app_database_provider.dart';
import '../features/auth/domain/auth_policy.dart';
import '../features/auth/presentation/access_setup_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/user_management_screen.dart';
import '../features/auth/presentation/user_editor_screen.dart';
import '../features/auth/presentation/security_settings_screen.dart';
import '../features/auth/presentation/biometric_pin_confirmation_screen.dart';
import '../features/app_manager/presentation/app_manager_contract_screen.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/bootstrap/presentation/business_settings_screen.dart';
import '../features/bootstrap/presentation/business_setup_screen.dart';
import '../features/cash/cash_screen.dart';
import '../features/home/home_screen.dart';
import '../features/catalog/presentation/catalog_screen.dart';
import '../features/catalog/presentation/product_editor_screen.dart';
import '../features/catalog/presentation/barcode_scanner_screen.dart';
import '../features/catalog/presentation/price_checker_screen.dart';
import '../features/updates/presentation/update_center_screen.dart';
import '../shared/navigation/main_shell.dart';
import '../shared/widgets/app_error_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  // Mantén una sola instancia del router. refreshListenable actualiza los redirects
  // cuando cambia la sesión sin destruir la pila de navegación activa.
  final session = ref.read(authSessionProvider);
  final database = ref.read(appDatabaseProvider);
  final startupRefresh = _RouterRefreshNotifier();
  void refreshRouter() => startupRefresh.refresh();
  session.addListener(refreshRouter);
  ref.listen(appStartupStateProvider, (previous, next) {
    startupRefresh.refresh();
  });

  final router = GoRouter(
    refreshListenable: startupRefresh,
    initialLocation: '/',
    debugLogDiagnostics: true,
    redirect: (context, state) async {
      final settings = await database.select(database.businessSettings).getSingleOrNull();
      final firstUser = await (database.select(database.appUsers)..limit(1)).getSingleOrNull();
      final businessConfigured = settings != null && settings.onboardingCompleted;
      final hasUsers = firstUser != null;
      // uri.path siempre representa la ruta solicitada completa, incluidos subniveles.
      final path = state.uri.path;
      final setupPath = path == '/configuracion-inicial';
      AppLogger.info(
        'redirect path=$path businessConfigured=$businessConfigured '
        'hasUsers=$hasUsers authenticated=${session.isAuthenticated}',
      );

      if (!businessConfigured) {
        return setupPath ? null : '/configuracion-inicial';
      }

      if (!hasUsers) {
        return path == '/configuracion-acceso' ? null : '/configuracion-acceso';
      }

      if (!session.isAuthenticated) {
        return path == '/iniciar-sesion' ? null : '/iniciar-sesion';
      }

      if (path == '/configuracion-inicial' ||
          path == '/configuracion-acceso' ||
          path == '/iniciar-sesion') {
        return '/';
      }

      if (path.startsWith('/usuarios') &&
          !session.can(AppPermission.manageUsers)) {
        return '/';
      }
      if ((path == '/inventario' || path.startsWith('/inventario/')) &&
          !session.can(AppPermission.manageInventory)) {
        return '/';
      }
      if ((path == '/configuracion' || path.startsWith('/seguridad') || path == '/app-manager') &&
          !session.can(AppPermission.manageSettings)) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/configuracion-acceso',
        builder: (context, state) => const AccessSetupScreen(),
      ),
      GoRoute(
        path: '/iniciar-sesion',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(path: '/seguridad', builder: (context, state) => const SecuritySettingsScreen(), routes: [GoRoute(path: 'confirmar-pin', builder: (context, state) => const BiometricPinConfirmationScreen())]),
      GoRoute(path: '/app-manager', builder: (context, state) => const AppManagerContractScreen()),
      GoRoute(
        path: '/usuarios',
        builder: (context, state) => const UserManagementScreen(),
        routes: [
          GoRoute(
            path: 'nuevo',
            builder: (context, state) => const UserEditorScreen(),
          ),
        ],
      ),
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
          return MainShell(navigationShell: navigationShell, location: state.uri.path);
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
                builder: (context, state) => const CatalogScreen(),
                routes: [
                  GoRoute(
                    path: 'producto/nuevo',
                    builder: (context, state) => ProductEditorScreen(
                      initialBarcode: state.uri.queryParameters['barcode'],
                    ),
                  ),
                  GoRoute(
                    path: 'producto/editar',
                    builder: (context, state) => ProductEditorScreen(
                      product: state.extra as Product?,
                    ),
                  ),
                  GoRoute(
                    path: 'escaner',
                    builder: (context, state) => const BarcodeScannerScreen(),
                  ),
                  GoRoute(
                    path: 'precios',
                    builder: (context, state) => const PriceCheckerScreen(),
                  ),
                ],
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

  ref.onDispose(() {
    session.removeListener(refreshRouter);
    router.dispose();
    startupRefresh.dispose();
  });
  return router;
});

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}
