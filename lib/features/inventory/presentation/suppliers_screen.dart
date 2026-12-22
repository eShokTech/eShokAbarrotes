import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';
import '../../../shared/widgets/app_content.dart';
import '../data/supplier_repository.dart';
import '../providers/supplier_providers.dart';

class SuppliersScreen extends ConsumerStatefulWidget {
  const SuppliersScreen({super.key});
  @override
  ConsumerState<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends ConsumerState<SuppliersScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _notes = TextEditingController();
  String? _editingId;
  bool _saving = false;
  String? _error;
  late Future<List<Supplier>> _suppliers;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _name.dispose(); _phone.dispose(); _notes.dispose();
    super.dispose();
  }

  void _reload() {
    _suppliers = ref.read(supplierRepositoryProvider).list(includeInactive: true);
  }

  void _clear() {
    _editingId = null;
    _name.clear(); _phone.clear(); _notes.clear();
    _error = null;
  }

  void _edit(Supplier supplier) {
    setState(() {
      _editingId = supplier.id;
      _name.text = supplier.name;
      _phone.text = supplier.phone ?? '';
      _notes.text = supplier.notes ?? '';
      _error = null;
    });
  }

  Future<void> _save() async {
    setState(() { _saving = true; _error = null; });
    try {
      await ref.read(supplierRepositoryProvider).save(
        id: _editingId, name: _name.text, phone: _phone.text, notes: _notes.text,
      );
      if (mounted) setState(() { _clear(); _reload(); });
    } catch (e) {
      if (mounted) setState(() => _error = e is SupplierValidationException ? e.message : 'No se pudo guardar el proveedor.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggle(Supplier supplier) async {
    await ref.read(supplierRepositoryProvider).setActive(supplier.id, !supplier.isActive);
    if (mounted) setState(_reload);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Proveedores')),
    body: AppContent(child: ListView(
      children: [
        Text(_editingId == null ? 'Nuevo proveedor' : 'Editar proveedor',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        TextField(controller: _name, maxLength: 120, decoration: const InputDecoration(labelText: 'Nombre del proveedor', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: _phone, maxLength: 40, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono (opcional)', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: _notes, maxLength: 500, maxLines: 2, decoration: const InputDecoration(labelText: 'Notas (opcional)', border: OutlineInputBorder())),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        const SizedBox(height: 10),
        FilledButton.icon(onPressed: _saving ? null : _save,
          icon: const Icon(Icons.save_outlined), label: Text(_saving ? 'Guardando...' : _editingId == null ? 'Guardar proveedor' : 'Actualizar proveedor')),
        if (_editingId != null) TextButton(onPressed: () => setState(_clear), child: const Text('Cancelar edición')),
        const Divider(height: 28),
        Text('Registrados', style: Theme.of(context).textTheme.titleMedium),
        FutureBuilder<List<Supplier>>(
          future: _suppliers,
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final rows = snapshot.data!;
            if (rows.isEmpty) return const Padding(padding: EdgeInsets.all(20), child: Text('Aún no hay proveedores. Puedes usar el inventario sin registrarlos.'));
            return Column(children: rows.map((supplier) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(supplier.name),
              subtitle: Text([if (supplier.phone?.isNotEmpty == true) supplier.phone!, if (!supplier.isActive) 'Inactivo'].join(' · ')),
              onTap: () => _edit(supplier),
              trailing: IconButton(
                tooltip: supplier.isActive ? 'Desactivar proveedor' : 'Activar proveedor',
                icon: Icon(supplier.isActive ? Icons.archive_outlined : Icons.unarchive_outlined),
                onPressed: () => _toggle(supplier),
              ),
            )).toList());
          },
        ),
      ],
    )),
  );
}
