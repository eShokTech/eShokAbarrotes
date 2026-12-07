import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_content.dart';
import '../data/inventory_repository.dart';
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
  }

  Future<void> _openMovement(Product product) async {
    final saved = await context.push<bool>(
      '/inventario/movimiento/nuevo',
      extra: product,
    );
    if (saved == true && mounted) setState(_reload);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AppContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Existencias',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Actualizar',
                onPressed: () => setState(_reload),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const Text('Controla entradas, salidas y ajustes de mercancía.'),
          const SizedBox(height: 12),
          FutureBuilder(
            future: _summary,
            builder: (context, snapshot) {
              final data = snapshot.data;
              if (data == null) {
                return const LinearProgressIndicator();
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Metric(label: 'Productos', value: '${data.products}'),
                  _Metric(label: 'Unidades', value: '${data.units}'),
                  _Metric(label: 'Stock bajo', value: '${data.lowStock}'),
                  _Metric(label: 'Agotados', value: '${data.outOfStock}'),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => context.push('/inventario/producto/nuevo'),
            icon: const Icon(Icons.add),
            label: const Text('Agregar producto'),
          ),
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
          Expanded(
            child: FutureBuilder<List<Product>>(
              future: _products,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const Center(child: Text('No se pudo cargar el inventario.'));
                }
                final products = snapshot.data ?? const <Product>[];
                if (products.isEmpty) {
                  return const Center(child: Text('No hay productos activos.'));
                }
                return ListView.separated(
                  itemCount: products.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final low = product.stockQuantity <= product.minimumStock;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                        '${product.category} · Mínimo: ${product.minimumStock} ${product.unit}',
                      ),
                      leading: CircleAvatar(
                        backgroundColor: low ? const Color(0xFFFFF0D9) : const Color(0xFFF0EAF9),
                        foregroundColor: low ? Colors.deepOrange : const Color(0xFF6C4AB6),
                        child: const Icon(Icons.inventory_2_outlined),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${product.stockQuantity} ${product.unit}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            product.stockQuantity == 0
                                ? 'Agotado'
                                : low ? 'Stock bajo' : 'Disponible',
                            style: TextStyle(
                              fontSize: 11,
                              color: low ? Colors.deepOrange : Colors.black54,
                            ),
                          ),
                        ],
                      ),
                          IconButton(
                            tooltip: 'Registrar movimiento',
                            onPressed: () => _openMovement(product),
                            icon: const Icon(Icons.swap_vert_circle_outlined),
                          ),
                        ],
                      ),
                      onTap: () => context.push('/inventario/producto/editar', extra: product),
                    );
                  },
                );
              },
            ),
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
  Widget build(BuildContext context) => Chip(
    label: Text('$label: $value'),
    avatar: const Icon(Icons.circle, size: 8),
  );
}
