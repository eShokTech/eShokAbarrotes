import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';
import '../../auth/providers/auth_providers.dart';
import '../data/inventory_repository.dart';
import '../../../shared/widgets/app_content.dart';
import '../providers/inventory_providers.dart';

class InventoryMovementScreen extends ConsumerStatefulWidget {
  const InventoryMovementScreen({super.key, this.product});

  final Product? product;

  @override
  ConsumerState<InventoryMovementScreen> createState() =>
      _InventoryMovementScreenState();
}

class _InventoryMovementScreenState extends ConsumerState<InventoryMovementScreen> {
  final _quantity = TextEditingController();
  final _reason = TextEditingController();
  late Future<List<Product>> _products;
  Product? _selectedProduct;
  StockMovementType _type = StockMovementType.entry;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedProduct = widget.product;
    _products = ref.read(inventoryRepositoryProvider).listStock();
  }

  @override
  void dispose() {
    _quantity.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final product = _selectedProduct;
    final quantity = int.tryParse(_quantity.text.trim());
    if (product == null) {
      setState(() => _error = 'Selecciona un producto.');
      return;
    }
    if (quantity == null || (quantity < 0) || (quantity == 0 && _type != StockMovementType.adjustment)) {
      setState(() => _error = _type == StockMovementType.adjustment
          ? 'Escribe una existencia real de cero o más.'
          : 'Escribe una cantidad entera mayor a cero.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(inventoryRepositoryProvider).registerMovement(
        productId: product.id,
        type: _type,
        quantity: quantity,
        reason: _reason.text,
        actorUserId: ref.read(authSessionProvider).userId,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on InventoryValidationException catch (exception) {
      if (mounted) {
        setState(() => _error = exception.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo registrar el movimiento.');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AppContent(
        child: Form(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              const Text(
                'Movimiento de inventario',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text('Registra una entrada, salida o conteo físico.'),
              const SizedBox(height: 18),
              FutureBuilder<List<Product>>(
                future: _products,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const LinearProgressIndicator();
                  }
                  final products = snapshot.data!;
                  return DropdownButtonFormField<Product>(
                    initialValue: _selectedProduct,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Producto',
                      border: OutlineInputBorder(),
                    ),
                    items: products.map((product) => DropdownMenuItem(
                      value: product,
                      child: Text(product.name, overflow: TextOverflow.ellipsis),
                    )).toList(),
                    onChanged: _saving ? null : (product) => setState(() => _selectedProduct = product),
                  );
                },
              ),
              const SizedBox(height: 14),
              SegmentedButton<StockMovementType>(
                segments: const [
                  ButtonSegment(value: StockMovementType.entry, label: Text('Entrada'), icon: Icon(Icons.add)),
                  ButtonSegment(value: StockMovementType.exit, label: Text('Salida'), icon: Icon(Icons.remove)),
                  ButtonSegment(value: StockMovementType.adjustment, label: Text('Ajuste'), icon: Icon(Icons.tune)),
                ],
                selected: {_type},
                onSelectionChanged: _saving
                    ? null
                    : (selection) => setState(() => _type = selection.first),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _quantity,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _type == StockMovementType.adjustment
                      ? 'Existencia real contada'
                      : 'Cantidad',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _reason,
                enabled: !_saving,
                maxLength: 240,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Motivo del movimiento',
                  hintText: 'Ej. Compra, merma, conteo físico',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Guardando...' : 'Guardar movimiento'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
