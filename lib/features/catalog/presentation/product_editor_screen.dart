import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_content.dart';
import '../data/product_repository.dart';
import '../providers/product_providers.dart';

class ProductEditorScreen extends ConsumerStatefulWidget {
  const ProductEditorScreen({super.key, this.product, this.initialBarcode});

  final Product? product;
  final String? initialBarcode;

  @override
  ConsumerState<ProductEditorScreen> createState() => _ProductEditorScreenState();
}

class _ProductEditorScreenState extends ConsumerState<ProductEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _category = TextEditingController(text: widget.product?.category ?? 'General');
  late final _description = TextEditingController(text: widget.product?.description ?? '');
  late final _barcode = TextEditingController(
    text: widget.product?.barcode ?? widget.initialBarcode ?? '',
  );
  late final _sku = TextEditingController(text: widget.product?.sku ?? '');
  late final _cost = TextEditingController(text: _moneyInput(widget.product?.costCents ?? 0));
  late final _price = TextEditingController(text: _moneyInput(widget.product?.priceCents ?? 0));
  late final _minimum = TextEditingController(
    text: (widget.product?.minimumStock ?? 0).toString(),
  );
  late String _unit = widget.product?.unit ?? 'pza';
  bool _saving = false;
  String? _error;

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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(productRepositoryProvider).save(
        id: widget.product?.id,
        name: _name.text,
        category: _category.text,
        description: _description.text,
        barcode: _barcode.text,
        sku: _sku.text,
        costCents: ProductRepository.parseMoneyToCents(_cost.text)!,
        priceCents: ProductRepository.parseMoneyToCents(_price.text)!,
        unit: _unit,
        minimumStock: int.parse(_minimum.text),
      );
      if (mounted) context.pop(true);
    } catch (exception) {
      if (mounted) {
        setState(() {
          _error = exception is ProductValidationException
              ? exception.message
              : 'No se pudo guardar el producto. Revisa los datos e inténtalo de nuevo.';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AppContent(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              Text(
                widget.product == null ? 'Nuevo producto' : 'Editar producto',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text('Completa la información de la mercancía. Los cambios se guardan en este dispositivo.'),
              const SizedBox(height: 20),
              TextFormField(
                controller: _name,
                autofocus: true,
                maxLength: 160,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nombre del producto',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'El nombre es obligatorio.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _category,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Escribe una categoría.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _barcode,
                maxLength: 64,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Código de barras',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.qr_code_2),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _sku,
                maxLength: 40,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'SKU / clave interna (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _unit,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Unidad de venta',
                  border: OutlineInputBorder(),
                ),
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
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cost,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Costo',
                        prefixText: r'$ ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => ProductRepository.parseMoneyToCents(
                        value ?? '',
                      ) == null ? 'Importe inválido.' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Precio de venta',
                        prefixText: r'$ ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final cents = ProductRepository.parseMoneyToCents(value ?? '');
                        return cents == null || cents <= 0
                            ? 'Debe ser mayor a cero.'
                            : null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _minimum,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Existencia mínima',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final parsed = int.tryParse(value ?? '');
                  return parsed == null || parsed < 0
                      ? 'Escribe una cantidad válida.'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Descripción (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Guardando...' : 'Guardar producto'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _saving ? null : () => context.pop(false),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
