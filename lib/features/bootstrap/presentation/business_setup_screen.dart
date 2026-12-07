import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_startup_state.dart';
import '../../../core/logging/app_logger.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/business_settings_provider.dart';

class BusinessSetupScreen extends ConsumerStatefulWidget {
  const BusinessSetupScreen({super.key});

  @override
  ConsumerState<BusinessSetupScreen> createState() =>
      _BusinessSetupScreenState();
}

class _BusinessSetupScreenState extends ConsumerState<BusinessSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController();
  final _legalNameController = TextEditingController();
  final _taxIdController = TextEditingController();
  final _taxRateController = TextEditingController(text: '16');

  String _currencyCode = 'MXN';
  bool _taxEnabled = false;
  bool _pricesIncludeTax = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _businessNameController.dispose();
    _legalNameController.dispose();
    _taxIdController.dispose();
    _taxRateController.dispose();
    super.dispose();
  }

  int? _taxRateToBasisPoints(String value) {
    final normalized = value.trim();
    if (!RegExp(r'^\d{1,3}$').hasMatch(normalized)) {
      return null;
    }
    final percent = int.tryParse(normalized);
    if (percent == null || percent > 100) return null;
    return percent * 100;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final taxRate = _taxEnabled
          ? _taxRateToBasisPoints(_taxRateController.text)!
          : 0;

      await ref.read(businessSettingsRepositoryProvider).save(
        businessName: _businessNameController.text,
        legalName: _legalNameController.text,
        taxId: _taxIdController.text,
        currencyCode: _currencyCode,
        taxEnabled: _taxEnabled,
        taxRateBasisPoints: taxRate,
        pricesIncludeTax: _pricesIncludeTax,
        updateChannel: 'development',
      );

      ref.invalidate(currentBusinessSettingsProvider);
      ref.invalidate(appStartupStateProvider);
      AppLogger.info('onboarding: tienda guardada; abrir configuración de acceso');
      if (mounted) context.go('/configuracion-acceso');
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'No pudimos guardar la configuración. Inténtalo de nuevo.';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Configura tu tienda'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Color(0xFFF0EAF9),
                    foregroundColor: Color(0xFF6C4AB6),
                    child: Icon(Icons.storefront_rounded, size: 30),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    '¡Vamos a preparar tu negocio!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Estos datos se guardan en este dispositivo. Podrás ajustarlos más adelante.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54, height: 1.4),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _businessNameController,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 120,
                    decoration: const InputDecoration(
                      labelText: 'Nombre comercial',
                      hintText: 'Ej. Abarrotes La Esquina',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.store_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Escribe el nombre de tu tienda';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _legalNameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Razón social (opcional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _taxIdController,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 13,
                    decoration: const InputDecoration(
                      labelText: 'RFC (opcional)',
                      hintText: 'RFC de persona física o moral',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _currencyCode,
                    decoration: const InputDecoration(
                      labelText: 'Moneda principal',
                      helperText: 'MXN · Peso mexicano  |  USD · Dólar estadounidense',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'MXN', child: Text('MXN')),
                      DropdownMenuItem(value: 'USD', child: Text('USD')),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _currencyCode = value);
                    },
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Impuestos',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Manejar impuestos'),
                    subtitle: const Text(
                      'Actívalo si necesitas calcular impuestos en tus precios y ventas.',
                    ),
                    value: _taxEnabled,
                    onChanged: (value) => setState(() => _taxEnabled = value),
                  ),
                  if (_taxEnabled) ...[
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _taxRateController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Tasa de impuesto (%)',
                        hintText: '16',
                        suffixText: '%',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (!_taxEnabled) return null;
                        if (value == null ||
                            _taxRateToBasisPoints(value) == null) {
                          return 'Usa un porcentaje entero entre 0 y 100';
                        }
                        return null;
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Precios con impuesto incluido'),
                      value: _pricesIncludeTax,
                      onChanged: (value) =>
                          setState(() => _pricesIncludeTax = value),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: Color(0xFFB3261E)),
                    ),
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
                        : const Icon(Icons.check_rounded),
                    label: Text(_saving ? 'Guardando...' : 'Guardar y continuar'),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'La configuración inicial no requiere conexión a Internet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
