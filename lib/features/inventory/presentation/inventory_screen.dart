import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_content.dart';
import '../providers/inventory_providers.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final _search = TextEditingController();
  late Future<List<Product>> _products;
  late Future<({int products, int units, int lowStock, int outOfStock})> _summary;
  late Future<InventoryPreference> _preferences;
  late Future<List<Product>> _alerts;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() {
    final repository = ref.read(inventoryRepositoryProvider);
    _products = repository.listStock(search: _search.text);
    _summary = repository.summary();
    _preferences = repository.getPreferences();
    _alerts = repository.listAlerts();
  }

  Future<void> _openMovement(Product product) async {
    final saved = await context.push<bool>('/inventario/movimiento/nuevo', extra: product);
    if (saved == true && mounted) setState(_reload);
  }

  Future<void> _saveAlertPreferences(InventoryPreference current, {
    bool? low, bool? out,
  }) async {
    await ref.read(inventoryRepositoryProvider).savePreferences(
      lowStockAlertsEnabled: low ?? current.lowStockAlertsEnabled,
      outOfStockAlertsEnabled: out ?? current.outOfStockAlertsEnabled,
    );
    if (mounted) setState(_reload);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AppContent(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Row(children: [
            const Expanded(child: Text('Existencias', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
            IconButton(tooltip: 'Actualizar', onPressed: () => setState(_reload), icon: const Icon(Icons.refresh)),
          ]),
          const Text('Controla entradas, salidas, conteos y alertas de mercancía.'),
          const SizedBox(height: 12),
          FutureBuilder(
            future: _summary,
            builder: (context, snapshot) {
              final data = snapshot.data;
              if (data == null) return const LinearProgressIndicator();
              return Wrap(spacing: 8, runSpacing: 8, children: [
                _Metric(label: 'Productos', value: '${data.products}'),
                _Metric(label: 'Unidades', value: '${data.units}'),
                _Metric(label: 'Stock bajo', value: '${data.lowStock}'),
                _Metric(label: 'Agotados', value: '${data.outOfStock}'),
              ]);
            },
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<Product>>(
            future: _alerts,
            builder: (context, snapshot) {
              final alerts = snapshot.data ?? const <Product>[];
              if (alerts.isEmpty) return const SizedBox.shrink();
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.warning_amber_rounded, color: Colors.deepOrange),
                  title: Text('${alerts.length} productos requieren atención'),
                  subtitle: Text(alerts.take(3).map((p) => p.name).join(' · ')),
                ),
              );
            },
          ),
          FutureBuilder<InventoryPreference>(
            future: _preferences,
            builder: (context, snapshot) {
              final preferences = snapshot.data;
              if (preferences == null) return const SizedBox.shrink();
              return ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Configurar alertas'),
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Avisar cuando el stock esté bajo'),
                    value: preferences.lowStockAlertsEnabled,
                    onChanged: (value) => _saveAlertPreferences(preferences, low: value),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Avisar cuando un producto se agote'),
                    value: preferences.outOfStockAlertsEnabled,
                    onChanged: (value) => _saveAlertPreferences(preferences, out: value),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => context.push('/inventario/producto/nuevo'),
            icon: const Icon(Icons.add),
            label: const Text('Agregar producto'),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: () => context.push('/inventario/historial'),
              icon: const Icon(Icons.history),
              label: const Text('Movimientos'),
            )),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(
              onPressed: () => context.push('/inventario/conteos'),
              icon: const Icon(Icons.fact_check_outlined),
              label: const Text('Conteos'),
            )),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: () => context.push('/inventario/proveedores'),
              icon: const Icon(Icons.local_shipping_outlined),
              label: const Text('Proveedores'),
            )),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(
              onPressed: () => context.push('/inventario/reportes'),
              icon: const Icon(Icons.assessment_outlined),
              label: const Text('Reporte'),
            )),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: _search,
            onChanged: (_) => setState(_reload),
            decoration: const InputDecoration(
              hintText: 'Buscar producto, código o SKU',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<Product>>(
              future: _products,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
                if (snapshot.hasError) return const Center(child: Text('No se pudo cargar el inventario.'));
                final products = snapshot.data ?? const <Product>[];
                if (products.isEmpty) return const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No hay productos activos.')));
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: products.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final out = product.stockQuantity == 0;
                    final low = !out && product.stockQuantity <= product.minimumStock;
                    final warning = out || low;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${product.category} · Mínimo: ${product.minimumStock} ${product.unit}'),
                      leading: CircleAvatar(
                        backgroundColor: warning ? const Color(0xFFFFF0D9) : const Color(0xFFF0EAF9),
                        foregroundColor: warning ? Colors.deepOrange : const Color(0xFF6C4AB6),
                        child: const Icon(Icons.inventory_2_outlined),
                      ),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text('${product.stockQuantity} ${product.unit}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(out ? 'Agotado' : low ? 'Stock bajo' : 'Disponible', style: TextStyle(fontSize: 11, color: warning ? Colors.deepOrange : Colors.black54)),
                        ]),
                        IconButton(tooltip: 'Registrar movimiento', onPressed: () => _openMovement(product), icon: const Icon(Icons.swap_vert_circle_outlined)),
                      ]),
                      onTap: () => context.push('/inventario/producto/editar', extra: product),
                    );
                  },
                );
              },
            ),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: () => context.push('/inventario/precios'),
            icon: const Icon(Icons.price_check_outlined),
            label: const Text('Checador de precios'),
          ),
        ],
      ),
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Chip(label: Text('$label: $value'), avatar: const Icon(Icons.circle, size: 8));
}
