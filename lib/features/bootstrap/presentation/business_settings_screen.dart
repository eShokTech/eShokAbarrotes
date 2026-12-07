import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_startup_state.dart';

import '../providers/business_settings_provider.dart';

class BusinessSettingsScreen extends ConsumerWidget {
  const BusinessSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(currentBusinessSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Configuración de la tienda'), actions: [IconButton(tooltip: 'Usuarios y permisos', onPressed: () => context.push('/usuarios'), icon: const Icon(Icons.people_alt_outlined))]),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => const Center(
          child: Text('No pudimos cargar la configuración.'),
        ),
        data: (value) {
          if (value == null) {
            return const Center(child: Text('Configura primero tu tienda.'));
          }
          return _BusinessSettingsForm(
            businessName: value.businessName,
            legalName: value.legalName ?? '',
            taxId: value.taxId ?? '',
            taxRateBasisPoints: value.taxRateBasisPoints,
            currencyCode: value.currencyCode,
            timezoneId: value.timezoneId,
            localeCode: value.localeCode,
            defaultUnit: value.defaultUnit,
            quantityDecimalPlaces: value.quantityDecimalPlaces,
            taxEnabled: value.taxEnabled,
            pricesIncludeTax: value.pricesIncludeTax,
            updateChannel: value.updateChannel,
            appManagerStatus: value.appManagerStatus,
          );
        },
      ),
    );
  }
}

class _BusinessSettingsForm extends ConsumerStatefulWidget {
  const _BusinessSettingsForm({
    required this.businessName,
    required this.legalName,
    required this.taxId,
    required this.taxRateBasisPoints,
    required this.currencyCode,
    required this.timezoneId,
    required this.localeCode,
    required this.defaultUnit,
    required this.quantityDecimalPlaces,
    required this.taxEnabled,
    required this.pricesIncludeTax,
    required this.updateChannel,
    required this.appManagerStatus,
  });

  final String businessName;
  final String legalName;
  final String taxId;
  final int taxRateBasisPoints;
  final String currencyCode;
  final String timezoneId;
  final String localeCode;
  final String defaultUnit;
  final int quantityDecimalPlaces;
  final bool taxEnabled;
  final bool pricesIncludeTax;
  final String updateChannel;
  final String appManagerStatus;

  @override
  ConsumerState<_BusinessSettingsForm> createState() =>
      _BusinessSettingsFormState();
}

class _BusinessSettingsFormState
    extends ConsumerState<_BusinessSettingsForm> {
  late final _formKey = GlobalKey<FormState>();
  late final _businessName = TextEditingController(text: widget.businessName);
  late final _legalName = TextEditingController(text: widget.legalName);
  late final _taxId = TextEditingController(text: widget.taxId);
  late final _taxRate = TextEditingController(
    text: (widget.taxRateBasisPoints / 100).toStringAsFixed(0),
  );

  late String _currency = widget.currencyCode;
  late String _timezone = widget.timezoneId;
  late String _locale = widget.localeCode;
  late String _unit = widget.defaultUnit;
  late int _quantityDecimals = widget.quantityDecimalPlaces;
  late bool _taxEnabled = widget.taxEnabled;
  late bool _pricesIncludeTax = widget.pricesIncludeTax;
  late String _updateChannel = widget.updateChannel;
  bool _saving = false;
  bool _confirmingReset = false;
  String? _error;

  @override
  void dispose() {
    _businessName.dispose();
    _legalName.dispose();
    _taxId.dispose();
    _taxRate.dispose();
    super.dispose();
  }

  int? _taxRateToBasisPoints(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty || normalized.length > 3 ||
        !normalized.codeUnits.every((digit) => digit >= 48 && digit <= 57)) {
      return null;
    }
    final percent = int.tryParse(normalized);
    if (percent == null || percent > 100) {
      return null;
    }
    return percent * 100;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(businessSettingsRepositoryProvider).save(
        businessName: _businessName.text,
        legalName: _legalName.text,
        taxId: _taxId.text,
        currencyCode: _currency,
        taxEnabled: _taxEnabled,
        taxRateBasisPoints:
            _taxEnabled ? _taxRateToBasisPoints(_taxRate.text)! : 0,
        pricesIncludeTax: _pricesIncludeTax,
        timezoneId: _timezone,
        localeCode: _locale,
        quantityDecimalPlaces: _quantityDecimals,
        defaultUnit: _unit,
        updateChannel: _updateChannel,
      );
      ref.invalidate(currentBusinessSettingsProvider);
      if (mounted) {
        context.pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'No pudimos guardar los cambios. Inténtalo de nuevo.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(child: ListTile(leading: const Icon(Icons.security_outlined), title: const Text('Seguridad y acceso'), subtitle: const Text('Configurar biometría del Administrador'), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/seguridad'))),
                Card(child: ListTile(leading: const Icon(Icons.hub_outlined), title: const Text('eShok App Manager'), subtitle: const Text('Identidad de instalación e integración'), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/app-manager'))),
                const SizedBox(height: 16),
                const Text(
                  'Datos del negocio',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _businessName,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Nombre comercial',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'El nombre comercial es obligatorio'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _legalName,
                  decoration: const InputDecoration(
                    labelText: 'Razón social (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _taxId,
                  maxLength: 13,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'RFC (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Región y cantidades',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                _dropdown<String>(
                  label: 'Moneda',
                  value: _currency,
                  values: const {
                    'MXN': 'MXN · Peso mexicano',
                    'USD': 'USD · Dólar estadounidense',
                  },
                  onChanged: (value) => setState(() => _currency = value),
                ),
                const SizedBox(height: 12),
                _dropdown<String>(
                  label: 'Formato regional',
                  value: _locale,
                  values: const {
                    'es_MX': 'Español (México)',
                    'en_US': 'Inglés (Estados Unidos)',
                  },
                  onChanged: (value) => setState(() => _locale = value),
                ),
                const SizedBox(height: 12),
                _dropdown<String>(
                  label: 'Zona horaria',
                  value: _timezone,
                  values: const {
                    'local': 'Usar zona horaria del dispositivo',
                    'America/Matamoros': 'Matamoros / Reynosa',
                    'America/Mexico_City': 'Ciudad de México',
                    'America/Cancun': 'Cancún',
                    'America/Tijuana': 'Tijuana',
                  },
                  onChanged: (value) => setState(() => _timezone = value),
                ),
                const SizedBox(height: 12),
                _dropdown<int>(
                  label: 'Decimales para cantidades',
                  value: _quantityDecimals,
                  values: const {
                    0: '0 · Piezas enteras',
                    2: '2 · Dos decimales',
                    3: '3 · Tres decimales',
                  },
                  onChanged: (value) =>
                      setState(() => _quantityDecimals = value),
                ),
                const SizedBox(height: 12),
                _dropdown<String>(
                  label: 'Unidad predeterminada',
                  value: _unit,
                  values: const {
                    'pza': 'Pieza (pza)',
                    'kg': 'Kilogramo (kg)',
                    'g': 'Gramo (g)',
                    'l': 'Litro (L)',
                    'ml': 'Mililitro (ml)',
                    'caja': 'Caja',
                  },
                  onChanged: (value) => setState(() => _unit = value),
                ),
                _dropdown<String>(
                  label: 'Canal de actualizaciones',
                  value: _updateChannel,
                  values: const {
                    'stable': 'Estable · Próximamente',
                    'beta': 'Beta · Próximamente',
                    'development': 'Desarrollo · Canal disponible',
                  },
                  enabledValues: const {'development'},
                  onChanged: (value) => setState(() => _updateChannel = value),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.system_update_alt),
                    title: const Text('Actualizaciones'),
                    subtitle: const Text(
                      'Buscar, descargar e instalar nuevas versiones de eShokAbarrotes.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/actualizaciones'),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Impuestos',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Manejar impuestos'),
                  value: _taxEnabled,
                  onChanged: (value) => setState(() => _taxEnabled = value),
                ),
                if (_taxEnabled) ...[
                  TextFormField(
                    controller: _taxRate,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Tasa de impuesto (%)',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        _taxRateToBasisPoints(value ?? '') == null
                        ? 'Usa un porcentaje entero entre 0 y 100'
                        : null,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Precios con impuesto incluido'),
                    value: _pricesIncludeTax,
                    onChanged: (value) =>
                        setState(() => _pricesIncludeTax = value),
                  ),
                ],
                const SizedBox(height: 22),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(children: [Icon(Icons.devices_other_outlined), SizedBox(width: 10), Text('eShok App Manager', style: TextStyle(fontWeight: FontWeight.w800))]),
                        const SizedBox(height: 8),
                        Text(widget.appManagerStatus == 'linked' ? 'Esta instalación está vinculada.' : 'Estado: Sin vincular', style: const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        const Text('La identidad local está preparada para la integración. La vinculación y administración remota se habilitarán en una fase posterior.'),
                      ],
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Guardando...' : 'Guardar cambios'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _saving ? null : () => setState(() => _confirmingReset = true),
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('Restablecer configuración inicial'),
                ),
                if (_confirmingReset) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '¿Restablecer la configuración inicial?',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Volverá a aparecer el asistente. Tus productos, ventas e historial se conservarán.',
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _saving
                                      ? null
                                      : () => setState(() => _confirmingReset = false),
                                  child: const Text('Cancelar'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton(
                                  onPressed: _saving ? null : _confirmReset,
                                  child: const Text('Sí, restablecer'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const Text('Este restablecimiento conserva productos, ventas, partidas, auditoría e identificadores. Solo reinicia los ajustes y vuelve a mostrar el asistente.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),

              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset() async {
    setState(() { _saving = true; _error = null; });
    try {
      await ref.read(businessSettingsRepositoryProvider).resetToSetup();
      if (mounted) setState(() => _confirmingReset = false);
      ref.invalidate(appStartupStateProvider);
      ref.invalidate(currentBusinessSettingsProvider);
      if (mounted) {
        context.go('/configuracion-inicial');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No pudimos restablecer la configuración. Tus datos siguen intactos.');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _dropdown<T>({
    required String label,
    required T value,
    required Map<T, String> values,
    Set<T>? enabledValues,
    required ValueChanged<T> onChanged,
  }) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: values.entries
          .map((entry) => DropdownMenuItem<T>(
                value: entry.key,
                enabled: enabledValues == null || enabledValues.contains(entry.key),
                child: Text(entry.value, overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: (next) {
        if (next != null) {
          onChanged(next);
        }
      },
    );
  }
}
