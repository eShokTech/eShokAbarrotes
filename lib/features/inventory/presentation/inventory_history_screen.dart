import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_content.dart';
import '../data/inventory_repository.dart';
import '../providers/inventory_providers.dart';

class InventoryHistoryScreen extends ConsumerStatefulWidget {
  const InventoryHistoryScreen({super.key});
  @override
  ConsumerState<InventoryHistoryScreen> createState() => _InventoryHistoryScreenState();
}

class _InventoryHistoryScreenState extends ConsumerState<InventoryHistoryScreen> {
  StockMovementType? _type;
  String? _productId;
  DateTime? _from;
  DateTime? _to;
  late Future<List<StockMovement>> _movements;
  late Future<List<Product>> _products;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final repository = ref.read(inventoryRepositoryProvider);
    _movements = repository.listMovements(productId: _productId, type: _type, from: _from, to: _to);
    _products = (repository.database.select(repository.database.products)
      ..orderBy([(row) => OrderingTerm.asc(row.name)])).get();
  }

  String _date(DateTime? value) => value == null ? 'Cualquier fecha' : '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: AppContent(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Historial de movimientos', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      const Text('Consulta entradas, salidas y ajustes registrados.'),
      const SizedBox(height: 12),
      FutureBuilder<List<Product>>(
        future: _products,
        builder: (context, snapshot) {
          final products = snapshot.data ?? const <Product>[];
          return DropdownButtonFormField<String?>(
            initialValue: _productId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Producto', border: OutlineInputBorder()),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('Todos los productos')),
              ...products.map((p) => DropdownMenuItem<String?>(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))),
            ],
            onChanged: (value) => setState(() { _productId = value; _reload(); }),
          );
        },
      ),
      const SizedBox(height: 8),
      DropdownButtonFormField<StockMovementType?>(
        initialValue: _type,
        decoration: const InputDecoration(labelText: 'Tipo de movimiento', border: OutlineInputBorder()),
        items: const [
          DropdownMenuItem<StockMovementType?>(value: null, child: Text('Todos')),
          DropdownMenuItem(value: StockMovementType.entry, child: Text('Entradas')),
          DropdownMenuItem(value: StockMovementType.exit, child: Text('Salidas')),
          DropdownMenuItem(value: StockMovementType.adjustment, child: Text('Ajustes')),
        ],
        onChanged: (value) => setState(() { _type = value; _reload(); }),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        OutlinedButton(onPressed: () async {
          final picked = await showDatePicker(context: context, initialDate: _from ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
          if (picked != null && mounted) setState(() { _from = DateTime(picked.year, picked.month, picked.day); _reload(); });
        }, child: Text('Desde: ${_date(_from)}')),
        OutlinedButton(onPressed: () async {
          final picked = await showDatePicker(context: context, initialDate: _to ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
          if (picked != null && mounted) setState(() { _to = DateTime(picked.year, picked.month, picked.day, 23, 59, 59, 999); _reload(); });
        }, child: Text('Hasta: ${_date(_to)}')),
        TextButton(onPressed: () => setState(() { _from = null; _to = null; _type = null; _productId = null; _reload(); }), child: const Text('Limpiar')),
      ]),
      const SizedBox(height: 8),
      Expanded(child: FutureBuilder<List<StockMovement>>(
        future: _movements,
        builder: (context, movementSnapshot) {
          if (movementSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (movementSnapshot.hasError) return const Center(child: Text('No se pudo cargar el historial.'));
          final movements = movementSnapshot.data ?? const <StockMovement>[];
          if (movements.isEmpty) return const Center(child: Text('No hay movimientos con esos filtros.'));
          return FutureBuilder<List<Product>>(
            future: _products,
            builder: (context, productSnapshot) {
              final names = {for (final p in productSnapshot.data ?? const <Product>[]) p.id: p.name};
              return ListView.separated(
                itemCount: movements.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final movement = movements[index];
                  final type = StockMovementType.values.firstWhere((v) => v.name == movement.movementType, orElse: () => StockMovementType.adjustment);
                  final date = movement.createdAt.toLocal();
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(child: Icon(type == StockMovementType.entry ? Icons.add : type == StockMovementType.exit ? Icons.remove : Icons.tune)),
                    title: Text(names[movement.productId] ?? 'Producto eliminado'),
                    subtitle: Text('${type.label} · ${movement.previousQuantity} → ${movement.newQuantity}\n${movement.reason} · ${date.day}/${date.month}/${date.year}'),
                    isThreeLine: true,
                    trailing: Text('${movement.quantity}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  );
                },
              );
            },
          );
        },
      )),
    ]))),
  );
}
