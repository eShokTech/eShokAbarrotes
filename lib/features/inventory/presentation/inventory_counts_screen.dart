import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_content.dart';
import '../../auth/providers/auth_providers.dart';
import '../providers/inventory_providers.dart';

class InventoryCountsScreen extends ConsumerStatefulWidget {
  const InventoryCountsScreen({super.key});
  @override
  ConsumerState<InventoryCountsScreen> createState() => _InventoryCountsScreenState();
}

class _InventoryCountsScreenState extends ConsumerState<InventoryCountsScreen> {
  late Future<List<StockCount>> _counts;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => _counts = ref.read(inventoryRepositoryProvider).listCountSessions();

  Future<void> _create() async {
    setState(() => _creating = true);
    try {
      final now = DateTime.now();
      final title = 'Conteo ${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final count = await ref.read(inventoryRepositoryProvider).createCountSession(
        title: title, actorUserId: ref.read(authSessionProvider).userId,
      );
      if (mounted) {
        await context.push('/inventario/conteos/${count.id}');
        if (mounted) setState(_reload);
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error is Exception ? error.toString().replaceFirst('Instance of ', '') : 'No se pudo iniciar el conteo.')));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: AppContent(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Conteos físicos', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      const Text('Crea un conteo por lote, captura las existencias reales y aplica las diferencias en una sola operación.'),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: _creating ? null : _create, icon: const Icon(Icons.playlist_add_check), label: Text(_creating ? 'Preparando conteo...' : 'Iniciar conteo nuevo')),
      const SizedBox(height: 12),
      Expanded(child: FutureBuilder(
        future: _counts,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) return const Center(child: Text('No se pudieron cargar los conteos.'));
          final counts = snapshot.data ?? [];
          if (counts.isEmpty) return const Center(child: Text('Todavía no hay conteos registrados.'));
          return ListView.separated(
            itemCount: counts.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final count = counts[index];
              final completed = count.status == 'completed';
              return ListTile(
                leading: Icon(completed ? Icons.task_alt : Icons.pending_actions, color: completed ? Colors.green : Colors.deepOrange),
                title: Text(count.title),
                subtitle: Text(completed ? 'Finalizado' : 'Pendiente de captura'),
                trailing: const Icon(Icons.chevron_right),
                onTap: completed ? null : () => context.push('/inventario/conteos/${count.id}').then((_) { if (mounted) setState(_reload); }),
              );
            },
          );
        },
      )),
    ]))),
  );
}
