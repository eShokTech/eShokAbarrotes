import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_content.dart';
import '../data/product_repository.dart';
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
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: product?.name ?? '');
    final category = TextEditingController(text: product?.category ?? 'General');
    final description = TextEditingController(text: product?.description ?? '');
    final barcode = TextEditingController(text: product?.barcode ?? '');
    final sku = TextEditingController(text: product?.sku ?? '');
    final cost = TextEditingController(text: _moneyInput(product?.costCents ?? 0));
    final price = TextEditingController(text: _moneyInput(product?.priceCents ?? 0));
    final minimum = TextEditingController(text: (product?.minimumStock ?? 0).toString());
    var unit = product?.unit ?? 'pza';

    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(product == null ? 'Nuevo producto' : 'Editar producto'),
          scrollable: true,
          content: SizedBox(
            width: 480,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(controller: name, autofocus: true, maxLength: 160, decoration: const InputDecoration(labelText: 'Nombre del producto', border: OutlineInputBorder()), validator: (value) => value == null || value.trim().isEmpty ? 'El nombre es obligatorio.' : null),
                  const SizedBox(height: 10),
                  TextFormField(controller: category, maxLength: 80, decoration: const InputDecoration(labelText: 'Categoría', border: OutlineInputBorder()), validator: (value) => value == null || value.trim().isEmpty ? 'Escribe una categoría.' : null),
                  const SizedBox(height: 10),
                  TextFormField(controller: barcode, maxLength: 64, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Código de barras (opcional)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.qr_code_2))),
                  const SizedBox(height: 10),
                  TextFormField(controller: sku, maxLength: 40, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'SKU / clave interna (opcional)', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: unit,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Unidad de venta', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'pza', child: Text('Pieza (pza)')),
                      DropdownMenuItem(value: 'kg', child: Text('Kilogramo (kg)')),
                      DropdownMenuItem(value: 'g', child: Text('Gramo (g)')),
                      DropdownMenuItem(value: 'l', child: Text('Litro (L)')),
                      DropdownMenuItem(value: 'ml', child: Text('Mililitro (ml)')),
                      DropdownMenuItem(value: 'caja', child: Text('Caja')),
                      DropdownMenuItem(value: 'paquete', child: Text('Paquete')),
                      DropdownMenuItem(value: 'botella', child: Text('Botella')),
                    ],
                    onChanged: (value) => setDialogState(() => unit = value ?? unit),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: TextFormField(controller: cost, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Costo', prefixText: r'$ ', border: OutlineInputBorder()), validator: (value) => ProductRepository.parseMoneyToCents(value ?? '') == null ? 'Importe inválido.' : null)),
                    const SizedBox(width: 10),
                    Expanded(child: TextFormField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Precio de venta', prefixText: r'$ ', border: OutlineInputBorder()), validator: (value) { final cents = ProductRepository.parseMoneyToCents(value ?? ''); return cents == null || cents <= 0 ? 'Debe ser mayor a cero.' : null; })),
                  ]),
                  const SizedBox(height: 10),
                  TextFormField(controller: minimum, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Existencia mínima (para alertas futuras)', border: OutlineInputBorder()), validator: (value) { final parsed = int.tryParse(value ?? ''); return parsed == null || parsed < 0 ? 'Escribe una cantidad válida.' : null; }),
                  const SizedBox(height: 10),
                  TextFormField(controller: description, maxLength: 500, maxLines: 2, decoration: const InputDecoration(labelText: 'Descripción (opcional)', border: OutlineInputBorder())),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () { if (formKey.currentState!.validate()) { Navigator.pop(dialogContext, true); } }, child: Text(product == null ? 'Guardar producto' : 'Guardar cambios')),
          ],
        ),
      ),
    );

    if (accepted == true && mounted) {
      try {
        await ref.read(productRepositoryProvider).save(
          id: product?.id,
          name: name.text,
          category: category.text,
          description: description.text,
          barcode: barcode.text,
          sku: sku.text,
          costCents: ProductRepository.parseMoneyToCents(cost.text)!,
          priceCents: ProductRepository.parseMoneyToCents(price.text)!,
          unit: unit,
          minimumStock: int.parse(minimum.text),
        );
        if (mounted) {
          setState(_reload);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(product == null ? 'Producto guardado.' : 'Producto actualizado.')));
        }
      } catch (exception) {
        if (mounted) {
          final message = exception is ProductValidationException ? exception.message : 'No se pudo guardar el producto. Revisa que el código y SKU no estén repetidos.';
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        }
      }
    }

    name.dispose();
    category.dispose();
    description.dispose();
    barcode.dispose();
    sku.dispose();
    cost.dispose();
    price.dispose();
    minimum.dispose();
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
  String _moneyInput(int cents) => '\${cents ~/ 100}.\${(cents % 100).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton.extended(onPressed: () => _showEditor(), icon: const Icon(Icons.add), label: const Text('Nuevo producto')),
    body: AppContent(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Catálogo de productos', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Administra nombres, códigos, categorías, costos y precios de venta.'),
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
                    if (product.barcode != null) 'Código: \${product.barcode}',
                    if (product.sku != null) 'SKU: \${product.sku}',
                    if (!product.isActive) 'Archivado',
                  ].join(' · ');
                  return Card(child: ListTile(
                    leading: const CircleAvatar(backgroundColor: Color(0xFFF0EAF9), foregroundColor: Color(0xFF6C4AB6), child: Icon(Icons.inventory_2_outlined)),
                    title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(details, maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(_currency(product.priceCents), style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('Costo \${_currency(product.costCents)}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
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
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(28),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const CircleAvatar(radius: 34, backgroundColor: Color(0xFFF0EAF9), foregroundColor: Color(0xFF6C4AB6), child: Icon(Icons.inventory_2_outlined, size: 32)),
      const SizedBox(height: 14),
      Text(hasSearch ? 'No encontramos productos' : 'Tu catálogo está vacío', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(hasSearch ? 'Prueba con otro nombre, código de barras o SKU.' : 'Agrega tu primer producto para comenzar a organizar la mercancía.', textAlign: TextAlign.center),
      if (!hasSearch) ...[
        const SizedBox(height: 14),
        FilledButton.icon(onPressed: onCreate, icon: const Icon(Icons.add), label: const Text('Agregar primer producto')),
      ],
    ]),
  ));
}
