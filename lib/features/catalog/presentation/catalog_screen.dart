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
    final result = await showDialog<_ProductEditorResult>(
      context: context,
      builder: (_) => _ProductEditorDialog(product: product),
    );
    if (result == null || !mounted) return;

    try {
      await ref.read(productRepositoryProvider).save(
        id: product?.id,
        name: result.name,
        category: result.category,
        description: result.description,
        barcode: result.barcode,
        sku: result.sku,
        costCents: result.costCents,
        priceCents: result.priceCents,
        unit: result.unit,
        minimumStock: result.minimumStock,
      );
      if (!mounted) return;
      setState(_reload);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(product == null ? 'Producto guardado.' : 'Producto actualizado.')),
      );
    } catch (exception) {
      if (!mounted) return;
      final message = exception is ProductValidationException
          ? exception.message
          : 'No se pudo guardar el producto. Revisa que el código y SKU no estén repetidos.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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
  String _moneyInput(int cents) => '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';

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

class _ProductEditorResult {
  const _ProductEditorResult({
    required this.name,
    required this.category,
    required this.description,
    required this.barcode,
    required this.sku,
    required this.costCents,
    required this.priceCents,
    required this.unit,
    required this.minimumStock,
  });

  final String name;
  final String category;
  final String description;
  final String barcode;
  final String sku;
  final int costCents;
  final int priceCents;
  final String unit;
  final int minimumStock;
}

class _ProductEditorDialog extends StatefulWidget {
  const _ProductEditorDialog({required this.product});

  final Product? product;

  @override
  State<_ProductEditorDialog> createState() => _ProductEditorDialogState();
}

class _ProductEditorDialogState extends State<_ProductEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _category = TextEditingController(text: widget.product?.category ?? 'General');
  late final _description = TextEditingController(text: widget.product?.description ?? '');
  late final _barcode = TextEditingController(text: widget.product?.barcode ?? '');
  late final _sku = TextEditingController(text: widget.product?.sku ?? '');
  late final _cost = TextEditingController(text: _moneyInput(widget.product?.costCents ?? 0));
  late final _price = TextEditingController(text: _moneyInput(widget.product?.priceCents ?? 0));
  late final _minimum = TextEditingController(text: (widget.product?.minimumStock ?? 0).toString());
  late String _unit = widget.product?.unit ?? 'pza';

  static String _moneyInput(int cents) =>
      '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _description.dispose();
    _barcode.dispose();
    _sku.dispose();
    _cost.dispose();
    _price.dispose();
    _minimum.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_ProductEditorResult(
      name: _name.text.trim(),
      category: _category.text.trim(),
      description: _description.text.trim(),
      barcode: _barcode.text.trim(),
      sku: _sku.text.trim().toUpperCase(),
      costCents: ProductRepository.parseMoneyToCents(_cost.text)!,
      priceCents: ProductRepository.parseMoneyToCents(_price.text)!,
      unit: _unit,
      minimumStock: int.parse(_minimum.text),
    ));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.product == null ? 'Nuevo producto' : 'Editar producto'),
    scrollable: true,
    content: SizedBox(
      width: 480,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(controller: _name, autofocus: true, maxLength: 160, decoration: const InputDecoration(labelText: 'Nombre del producto', border: OutlineInputBorder()), validator: (value) => value == null || value.trim().isEmpty ? 'El nombre es obligatorio.' : null),
            const SizedBox(height: 10),
            TextFormField(controller: _category, maxLength: 80, decoration: const InputDecoration(labelText: 'Categoría', border: OutlineInputBorder()), validator: (value) => value == null || value.trim().isEmpty ? 'Escribe una categoría.' : null),
            const SizedBox(height: 10),
            TextFormField(controller: _barcode, maxLength: 64, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Código de barras (opcional)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.qr_code_2))),
            const SizedBox(height: 10),
            TextFormField(controller: _sku, maxLength: 40, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'SKU / clave interna (opcional)', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _unit,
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
              onChanged: (value) => setState(() => _unit = value ?? _unit),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TextFormField(controller: _cost, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Costo', prefixText: r'$ ', border: OutlineInputBorder()), validator: (value) => ProductRepository.parseMoneyToCents(value ?? '') == null ? 'Importe inválido.' : null)),
              const SizedBox(width: 10),
              Expanded(child: TextFormField(controller: _price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Precio de venta', prefixText: r'$ ', border: OutlineInputBorder()), validator: (value) { final cents = ProductRepository.parseMoneyToCents(value ?? ''); return cents == null || cents <= 0 ? 'Debe ser mayor a cero.' : null; })),
            ]),
            const SizedBox(height: 10),
            TextFormField(controller: _minimum, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Existencia mínima (para alertas futuras)', border: OutlineInputBorder()), validator: (value) { final parsed = int.tryParse(value ?? ''); return parsed == null || parsed < 0 ? 'Escribe una cantidad válida.' : null; }),
            const SizedBox(height: 10),
            TextFormField(controller: _description, maxLength: 500, maxLines: 2, decoration: const InputDecoration(labelText: 'Descripción (opcional)', border: OutlineInputBorder())),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
      FilledButton(onPressed: _submit, child: Text(widget.product == null ? 'Guardar producto' : 'Guardar cambios')),
    ],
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
