import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_content.dart';
import '../../auth/providers/auth_providers.dart';
import '../providers/inventory_providers.dart';

class InventoryCountDetailScreen extends ConsumerStatefulWidget {
  const InventoryCountDetailScreen({super.key, required this.countId});
  final String countId;
  @override
  ConsumerState<InventoryCountDetailScreen> createState() => _InventoryCountDetailScreenState();
}

class _InventoryCountDetailScreenState extends ConsumerState<InventoryCountDetailScreen> {
  late Future<List<({StockCountLine line, Product product})>> _lines;
  final Map<String, TextEditingController> _controllers = {};
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _lines = ref.read(inventoryRepositoryProvider).getCountLines(widget.countId).then((lines) {
      for (final item in lines) {
        _controllers[item.line.productId] = TextEditingController();
      }
      return lines;
    });
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) { controller.dispose(); }
    super.dispose();
  }

  Future<void> _complete(List<({StockCountLine line, Product product})> lines) async {
    final quantities = <String, int>{};
    for (final item in lines) {
      final value = int.tryParse(_controllers[item.line.productId]!.text.trim());
      if (value == null || value < 0) {
        setState(() => _error = 'Captura una cantidad válida para cada producto. Puedes escribir cero.');
        return;
      }
      quantities[item.line.productId] = value;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await ref.read(inventoryRepositoryProvider).completeCountSession(
        countId: widget.countId,
        countedQuantities: quantities,
        actorUserId: ref.read(authSessionProvider).userId,
      );
      if (mounted) context.pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Instance of ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: AppContent(child: FutureBuilder(
      future: _lines,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return const Center(child: Text('No se pudo abrir el conteo.'));
        final lines = snapshot.data ?? [];
        if (lines.isEmpty) return const Center(child: Text('Este conteo no tiene productos.'));
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Captura de conteo', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('Escribe la existencia física de cada producto. Las diferencias se aplicarán al confirmar.'),
          const SizedBox(height: 12),
          Expanded(child: ListView.separated(
            itemCount: lines.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = lines[index];
              final product = item.product;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(product.name),
                subtitle: Text('Sistema: ${item.line.expectedQuantity} ${product.unit}'),
                trailing: SizedBox(
                  width: 100,
                  child: TextField(
                    controller: _controllers[item.line.productId],
                    enabled: !_saving,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.end,
                    decoration: InputDecoration(labelText: 'Contado', hintText: '${item.line.expectedQuantity}'),
                  ),
                ),
              );
            },
          )),
          if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          FilledButton(
            onPressed: _saving ? null : () => _complete(lines),
            child: Text(_saving ? 'Aplicando diferencias...' : 'Aplicar conteo y ajustar existencias'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _saving ? null : () => context.pop(false), child: const Text('Cancelar')),
        ]);
      },
    ))),
  );
}
