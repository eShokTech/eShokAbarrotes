import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_content.dart';
import '../providers/product_providers.dart';

class PriceCheckerScreen extends ConsumerStatefulWidget {
  const PriceCheckerScreen({super.key});

  @override
  ConsumerState<PriceCheckerScreen> createState() => _PriceCheckerScreenState();
}

class _PriceCheckerScreenState extends ConsumerState<PriceCheckerScreen> {
  final _barcode = TextEditingController();
  Product? _product;
  bool _searching = false;
  String? _message;

  @override
  void dispose() {
    _barcode.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code = await context.push<String>('/inventario/escaner');
    if (code == null || !mounted) return;
    _barcode.text = code;
    await _lookup();
  }

  Future<void> _lookup() async {
    final code = _barcode.text.trim();
    if (code.isEmpty) {
      setState(() {
        _product = null;
        _message = 'Escribe o escanea un código de barras.';
      });
      return;
    }
    setState(() {
      _searching = true;
      _message = null;
      _product = null;
    });
    try {
      final product = await ref.read(productRepositoryProvider).findByBarcode(code);
      if (!mounted) return;
      setState(() {
        _product = product;
        _message = product == null
            ? 'No encontramos un producto activo con ese código.'
            : null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'No pudimos consultar el precio. Inténtalo de nuevo.');
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  String _currency(int cents) => NumberFormat.currency(
    locale: 'es_MX',
    symbol: r'$',
  ).format(cents / 100);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AppContent(
        child: ListView(
          children: [
            Text(
              'Checador de precios',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            const Text('Escanea el código de barras o escríbelo para consultar el precio al instante.'),
            const SizedBox(height: 20),
            TextField(
              controller: _barcode,
              keyboardType: TextInputType.text,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _lookup(),
              decoration: const InputDecoration(
                labelText: 'Código de barras',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.qr_code_2),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _searching ? null : _scan,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Escanear'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _searching ? null : _lookup,
                    icon: const Icon(Icons.search),
                    label: const Text('Consultar'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (_searching)
              const Center(child: CircularProgressIndicator())
            else if (_product != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.check_circle, color: Color(0xFF2E7D32)),
                          SizedBox(width: 8),
                          Text('Producto encontrado', style: TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _product!.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(_product!.category),
                      const SizedBox(height: 18),
                      Text(
                        _currency(_product!.priceCents),
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: const Color(0xFF6C4AB6),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('Por ${_product!.unit}'),
                      if (_product!.barcode != null)
                        Text(
                          'Código: ${_product!.barcode}',
                          style: const TextStyle(color: Colors.black54),
                        ),
                    ],
                  ),
                ),
              )
            else if (_message != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(_message!, textAlign: TextAlign.center),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
