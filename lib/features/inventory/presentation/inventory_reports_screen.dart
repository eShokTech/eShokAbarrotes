import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';
import '../../../data/local/app_database_provider.dart';
import '../../../shared/widgets/app_content.dart';
import '../providers/supplier_providers.dart';

class InventoryReportsScreen extends ConsumerStatefulWidget {
  const InventoryReportsScreen({super.key});
  @override
  ConsumerState<InventoryReportsScreen> createState() => _InventoryReportsScreenState();
}

class _InventoryReportsScreenState extends ConsumerState<InventoryReportsScreen> {
  String? _supplierFilter;
  late Future<List<Product>> _products;
  late Future<List<Supplier>> _suppliers;
  final _money = NumberFormat.currency(locale: 'es_MX', symbol: r'$');

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final db = ref.read(appDatabaseProvider);
    _products = (db.select(db.products)..where((p) => p.isActive.equals(true))
      ..orderBy([(p) => OrderingTerm.asc(p.name)])).get();
    _suppliers = ref.read(supplierRepositoryProvider).list(includeInactive: true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reporte de inventario')),
    body: AppContent(child: FutureBuilder<List<Product>>(
      future: _products,
      builder: (context, productSnapshot) {
        if (!productSnapshot.hasData) return const Center(child: CircularProgressIndicator());
        return FutureBuilder<List<Supplier>>(
          future: _suppliers,
          builder: (context, supplierSnapshot) {
            if (!supplierSnapshot.hasData) return const Center(child: CircularProgressIndicator());
            final all = productSnapshot.data!;
            final suppliers = supplierSnapshot.data!;
            final filtered = all.where((p) {
              if (_supplierFilter == null) return true;
              if (_supplierFilter == '__general__') return p.supplierId == null;
              return p.supplierId == _supplierFilter;
            }).toList();
            final units = filtered.fold<int>(0, (sum, p) => sum + p.stockQuantity);
            final costValue = filtered.fold<int>(0, (sum, p) => sum + p.stockQuantity * p.costCents);
            final saleValue = filtered.fold<int>(0, (sum, p) => sum + p.stockQuantity * p.priceCents);
            final low = filtered.where((p) => p.stockQuantity > 0 && p.stockQuantity <= p.minimumStock).length;
            final out = filtered.where((p) => p.stockQuantity == 0).length;
            return ListView(children: [
              const Text('Consulta existencias y valor del inventario. Los artículos sin proveedor aparecen como Artículo general.'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _supplierFilter,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Filtrar por proveedor', border: OutlineInputBorder()),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Todos')),
                  const DropdownMenuItem<String?>(value: '__general__', child: Text('Artículo general')),
                  ...suppliers.map((s) => DropdownMenuItem<String?>(value: s.id, child: Text(s.isActive ? s.name : '${s.name} (inactivo)', overflow: TextOverflow.ellipsis))),
                ],
                onChanged: (value) => setState(() => _supplierFilter = value),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _ReportMetric('Productos', '${filtered.length}'),
                _ReportMetric('Unidades', '$units'),
                _ReportMetric('Stock bajo', '$low'),
                _ReportMetric('Agotados', '$out'),
              ]),
              const SizedBox(height: 12),
              Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Valor de existencias', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                _ValueRow('Valor a costo', _money.format(costValue / 100)),
                _ValueRow('Valor potencial de venta', _money.format(saleValue / 100)),
              ]))),
              const SizedBox(height: 12),
              const Text('Detalle de productos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              if (filtered.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('No hay productos en este filtro.')),
              ...filtered.map((p) {
                final supplierName = p.supplierId == null ? 'Artículo general' : suppliers.where((s) => s.id == p.supplierId).map((s) => s.name).firstOrNull ?? 'Proveedor no disponible';
                final status = p.stockQuantity == 0 ? 'Agotado' : p.stockQuantity <= p.minimumStock ? 'Stock bajo' : 'Disponible';
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('$supplierName · Mínimo: ${p.minimumStock} ${p.unit}\nCosto: ${_money.format(p.costCents / 100)} · Venta: ${_money.format(p.priceCents / 100)}'),
                  isThreeLine: true,
                  trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('${p.stockQuantity} ${p.unit}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(status, style: const TextStyle(fontSize: 11)),
                  ]),
                );
              }),
              const SizedBox(height: 12),
              const Text('Los indicadores de rotación y productos sin movimiento estarán disponibles cuando el punto de venta registre ventas reales. Este reporte no estima compras ni impone máximos de stock.'),
            ]);
          },
        );
      },
    )),
  );
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Chip(label: Text('$label: $value'));
}

class _ValueRow extends StatelessWidget {
  const _ValueRow(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [Expanded(child: Text(label)), Text(value, style: const TextStyle(fontWeight: FontWeight.w700))]),
  );
}
