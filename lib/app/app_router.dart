import 'package:go_router/go_router.dart';

import '../features/cash/cash_screen.dart';
import '../features/home/home_screen.dart';
import '../features/inventory/inventory_screen.dart';
import '../shared/navigation/main_shell.dart';
import '../shared/widgets/app_error_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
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
  errorBuilder: (context, state) => AppErrorScreen(
    message: state.error?.toString(),
  ),
);
