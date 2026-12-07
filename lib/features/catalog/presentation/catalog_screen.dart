import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_content.dart';
import '../providers/product_providers.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});
  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _search = TextEditingController();
  late Future<List<Product>> _productsFuture;
  bool _includeInactive = false;

  @override
  void initState() {
    super.initState();
    _productsFuture = ref.read(productRepositoryProvider).list();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() {
    _productsFuture = ref.read(productRepositoryProvider).list(
      search: _search.text,
      includeInactive: _includeInactive,
    );
  }

  Future<void> _showEditor({Product? product}) async {
    final saved = await context.push<bool>(
      product == null
          ? '/inventario/producto/nuevo'
          : '/inventario/producto/editar',
      extra: product,
    );
    if (saved == true && mounted) {
      setState(_reload);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            product == null ? 'Producto guardado.' : 'Producto actualizado.',
          ),
        ),
      );
    }
  }

  Future<void> _scanProduct() async {
    final barcode = await context.push<String>('/inventario/escaner');
    if (barcode == null || !mounted) return;
    final product = await ref.read(productRepositoryProvider).findByBarcode(barcode);
    if (!mounted) return;
    if (product != null) {
      await _showEditor(product: product);
    } else {
      await context.push('/inventario/producto/nuevo?barcode=${Uri.encodeQueryComponent(barcode)}');
      if (mounted) setState(_reload);
    }
  }

  Future<void> _toggleActive(Product product) async {
    try {
      await ref.read(productRepositoryProvider).setActive(product.id, !product.isActive);
      if (mounted) {
        setState(_reload);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo cambiar el estado del producto.')));
      }
    }
  }


  String _currency(int cents) => NumberFormat.currency(locale: 'es_MX', symbol: r'$').format(cents / 100);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AppContent(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Catálogo de productos', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Administra nombres, códigos, categorías, costos y precios de venta.'),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _showEditor(),
          icon: const Icon(Icons.add),
          label: const Text('Nuevo producto'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _scanProduct,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Escanear producto'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push('/inventario/precios'),
                icon: const Icon(Icons.price_check_outlined),
                label: const Text('Checador de precios'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _search,
          onChanged: (_) => setState(_reload),
          decoration: InputDecoration(
            hintText: 'Buscar por nombre, código o SKU',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _search.text.isEmpty ? null : IconButton(tooltip: 'Limpiar búsqueda', onPressed: () { _search.clear(); setState(_reload); }, icon: const Icon(Icons.close)),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Mostrar productos archivados'), value: _includeInactive, onChanged: (value) => setState(() { _includeInactive = value; _reload(); })),
        const SizedBox(height: 8),
        Expanded(
          child: FutureBuilder<List<Product>>(
            future: _productsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return const Center(child: Text('No pudimos cargar el catálogo.'));
              }
              final products = snapshot.data ?? [];
              if (products.isEmpty) {
                return _EmptyCatalog(hasSearch: _search.text.trim().isNotEmpty, onCreate: () => _showEditor());
              }
              return ListView.separated(
                padding: const EdgeInsets.only(bottom: 100),
                itemCount: products.length,
                separatorBuilder: (context, index) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final product = products[index];
                  final details = <String>[
                    product.category,
                    if (product.barcode != null) 'Código: ${product.barcode}',
                    if (product.sku != null) 'SKU: ${product.sku}',
                    if (!product.isActive) 'Archivado',
                  ].join(' · ');
                  return Card(child: ListTile(
                    leading: const CircleAvatar(backgroundColor: Color(0xFFF0EAF9), foregroundColor: Color(0xFF6C4AB6), child: Icon(Icons.inventory_2_outlined)),
                    title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(details, maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(_currency(product.priceCents), style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('Costo ${_currency(product.costCents)}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                      ]),
                      PopupMenuButton<String>(
                        tooltip: 'Acciones del producto',
                        onSelected: (action) {
                          if (action == 'edit') {
                            _showEditor(product: product);
                          } else if (action == 'toggle') {
                            _toggleActive(product);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(value: 'edit', child: Text('Editar producto')),
                          PopupMenuItem(value: 'toggle', child: Text(product.isActive ? 'Archivar producto' : 'Reactivar producto')),
                        ],
                      ),
                    ]),
                    onTap: () => _showEditor(product: product),
                  ));
                },
              );
            },
          ),
        ),
      ]),
    ),
  );
}

class _EmptyCatalog extends StatelessWidget {
  const _EmptyCatalog({required this.hasSearch, required this.onCreate});
  final bool hasSearch;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircleAvatar(radius: 28, backgroundColor: Color(0xFFF0EAF9), foregroundColor: Color(0xFF6C4AB6), child: Icon(Icons.inventory_2_outlined, size: 28)),
            const SizedBox(height: 10),
            Text(hasSearch ? 'No encontramos productos' : 'Tu catálogo está vacío', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(hasSearch ? 'Prueba con otro nombre, código de barras o SKU.' : 'Agrega tu primer producto para comenzar a organizar la mercancía.', textAlign: TextAlign.center),
            if (!hasSearch) ...[
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: onCreate, icon: const Icon(Icons.add), label: const Text('Agregar primer producto')),
            ],
          ]),
        ),
      ),
    ),
  );
}
