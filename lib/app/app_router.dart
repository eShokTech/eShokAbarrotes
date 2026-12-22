import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/logging/app_logger.dart';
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
import '../features/inventory/presentation/inventory_screen.dart';
import '../features/inventory/presentation/suppliers_screen.dart';
import '../features/inventory/presentation/inventory_reports_screen.dart';
import '../features/inventory/presentation/inventory_history_screen.dart';
import '../features/inventory/presentation/inventory_counts_screen.dart';
import '../features/inventory/presentation/inventory_count_detail_screen.dart';
import '../features/inventory/presentation/inventory_movement_screen.dart';
import '../features/catalog/presentation/product_editor_screen.dart';
import '../features/catalog/presentation/barcode_scanner_screen.dart';
import '../features/catalog/presentation/price_checker_screen.dart';
import '../features/updates/presentation/update_center_screen.dart';
import '../shared/navigation/main_shell.dart';
import '../shared/widgets/app_error_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.read(authSessionProvider);
  final database = ref.read(appDatabaseProvider);
  Future<({bool businessConfigured, bool hasUsers})>? startupSnapshot;

  Future<({bool businessConfigured, bool hasUsers})> loadStartupSnapshot() async {
    final settings = await database.select(database.businessSettings).getSingleOrNull();
    final firstUser = await (database.select(database.appUsers)..limit(1)).getSingleOrNull();
    return (
      businessConfigured: settings != null && settings.onboardingCompleted,
      hasUsers: firstUser != null,
    );
  }

  final router = GoRouter(
    refreshListenable: session,
    initialLocation: '/',
    debugLogDiagnostics: true,
    redirect: (context, state) async {
      final path = state.uri.path;
      startupSnapshot ??= loadStartupSnapshot();
      var startup = await startupSnapshot!;

      // Al terminar un asistente, refresca una sola vez el estado cacheado.
      if ((!startup.businessConfigured && path != '/configuracion-inicial') ||
          (startup.businessConfigured && !startup.hasUsers && path != '/configuracion-acceso')) {
        startupSnapshot = loadStartupSnapshot();
        startup = await startupSnapshot!;
      }
      final businessConfigured = startup.businessConfigured;

      AppLogger.info(
        'redirect path=$path businessConfigured=$businessConfigured '
        'authenticated=${session.isAuthenticated}',
      );

      if (!businessConfigured) {
        return path == '/configuracion-inicial'
            ? null
            : '/configuracion-inicial';
      }

      // Una sesión autenticada ya demuestra que el Administrador existe.
      // No consultes otra vez la tabla de usuarios durante su navegación.
      if (session.isAuthenticated) {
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
        if ((path == '/configuracion' ||
                path.startsWith('/seguridad') ||
                path == '/app-manager') &&
            !session.can(AppPermission.manageSettings)) {
          return '/';
        }
        return null;
      }

      if (!startup.hasUsers) {
        return path == '/configuracion-acceso'
            ? null
            : '/configuracion-acceso';
      }

      return path == '/iniciar-sesion' ? null : '/iniciar-sesion';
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
                builder: (context, state) => const InventoryScreen(),
                routes: [
                  GoRoute(
                    path: 'proveedores',
                    builder: (context, state) => const SuppliersScreen(),
                  ),
                  GoRoute(
                    path: 'reportes',
                    builder: (context, state) => const InventoryReportsScreen(),
                  ),
                  GoRoute(
                    path: 'historial',
                    builder: (context, state) => const InventoryHistoryScreen(),
                  ),
                  GoRoute(
                    path: 'conteos',
                    builder: (context, state) => const InventoryCountsScreen(),
                    routes: [
                      GoRoute(
                        path: ':countId',
                        builder: (context, state) => InventoryCountDetailScreen(
                          countId: state.pathParameters['countId']!,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'movimiento/nuevo',
                    builder: (context, state) => InventoryMovementScreen(
                      product: state.extra as Product?,
                    ),
                  ),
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

  ref.onDispose(router.dispose);
  return router;
});
