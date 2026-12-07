import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/providers/auth_providers.dart';
import '../../features/updates/providers/update_service_provider.dart';

class MainShell extends ConsumerWidget {
  const MainShell({required this.navigationShell, required this.location, super.key});

  final StatefulNavigationShell navigationShell;
  final String location;

  static const _titles = ['Inicio', 'Caja', 'Inventario'];

  void _selectBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  List<NavigationDestination> get _bottomDestinations => const [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: 'Inicio',
    ),
    NavigationDestination(
      icon: Icon(Icons.point_of_sale_outlined),
      selectedIcon: Icon(Icons.point_of_sale),
      label: 'Caja',
    ),
    NavigationDestination(
      icon: Icon(Icons.inventory_2_outlined),
      selectedIcon: Icon(Icons.inventory_2),
      label: 'Inventario',
    ),
  ];

  List<NavigationRailDestination> get _railDestinations => const [
    NavigationRailDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: Text('Inicio'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.point_of_sale_outlined),
      selectedIcon: Icon(Icons.point_of_sale),
      label: Text('Caja'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.inventory_2_outlined),
      selectedIcon: Icon(Icons.inventory_2),
      label: Text('Inventario'),
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = navigationShell.currentIndex;
    final updateState = ref.watch(availableAppUpdateProvider);
    final updateAvailable = updateState.hasValue && updateState.value != null;

    ref.listen(availableAppUpdateProvider, (previous, next) {
      final manifest = next.valueOrNull;
      if (manifest == null || previous?.valueOrNull != null) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Hay una actualización de eShokAbarrotes (${manifest.version}).',
            ),
            duration: const Duration(seconds: 8),
            action: SnackBarAction(
              label: 'Ver',
              onPressed: () => context.push('/actualizaciones'),
            ),
          ),
        );
      });
    });
    final isSubpage = location != '/' && location != '/caja' && location != '/inventario';
    final pageTitle = switch (location) {
      '/inventario/producto/nuevo' => 'Nuevo producto',
      '/inventario/producto/editar' => 'Editar producto',
      '/inventario/escaner' => 'Escáner de productos',
      '/inventario/precios' => 'Checador de precios',
      _ => _titles[currentIndex],
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        final isExtended = constraints.maxWidth >= 1000;

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: isSubpage
                ? IconButton(
                    tooltip: 'Regresar',
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back),
                  )
                : null,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'eShokAbarrotes',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  pageTitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
            actions: isSubpage ? const [] : [
              IconButton(tooltip: 'Cerrar sesión', onPressed: () => ref.read(authSessionProvider).signOut(), icon: const Icon(Icons.logout)),
              IconButton(
                tooltip: 'Configuración de la tienda',
                onPressed: () => context.push('/configuracion'),
                icon: const Icon(Icons.settings_outlined),
              ),
              IconButton(
                tooltip: updateAvailable
                    ? 'Hay una actualización disponible'
                    : 'Centro de actualizaciones',
                onPressed: () => context.push('/actualizaciones'),
                icon: Badge(
                  isLabelVisible: updateAvailable,
                  child: const Icon(Icons.system_update_alt_rounded),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Row(
            children: [
              if (isWide && !isSubpage)
                NavigationRail(
                  extended: isExtended,
                  labelType: isExtended
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  selectedIndex: currentIndex,
                  onDestinationSelected: _selectBranch,
                  destinations: _railDestinations,
                ),
              Expanded(child: navigationShell),
            ],
          ),
          bottomNavigationBar: isWide || isSubpage
              ? null
              : NavigationBar(
                  selectedIndex: currentIndex,
                  onDestinationSelected: _selectBranch,
                  destinations: _bottomDestinations,
                ),
        );
      },
    );
  }
}
