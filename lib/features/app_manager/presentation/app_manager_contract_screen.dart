import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../data/local/app_database_provider.dart';
import '../domain/app_manager_contracts.dart';

class AppManagerContractScreen extends ConsumerWidget {
  const AppManagerContractScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final database = ref.watch(appDatabaseProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('eShok App Manager')),
      body: FutureBuilder(
        future: database.select(database.businessSettings).getSingleOrNull(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final settings = snapshot.data;
          if (settings == null) {
            return const Center(child: Text('Primero configura tu tienda.'));
          }
          return ListView(padding: const EdgeInsets.all(20), children: [
            const Icon(Icons.hub_outlined, size: 48),
            Text('Identidad de esta instalación', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('Estos identificadores permitirán que App Manager reconozca la tienda y el negocio sin depender del nombre comercial.'),
            const SizedBox(height: 20),
            _IdentityTile(label: 'ID de instalación', value: settings.installationId),
            _IdentityTile(label: 'ID del negocio', value: settings.businessId),
            _IdentityTile(label: 'Nombre comercial', value: settings.businessName),
            _IdentityTile(label: 'Versión del protocolo', value: appManagerProtocolVersion.toString()),
            const SizedBox(height: 16),
            const Card(child: ListTile(leading: Icon(Icons.cloud_off_outlined), title: Text('Sin vincular'), subtitle: Text('La aplicación funciona de manera independiente. La vinculación remota se habilitará cuando el servicio App Manager implemente este contrato.'))),
            const Text('No se ha enviado información ni se ha creado una conexión remota.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
          ]);
        },
      ),
    );
  }
}

class _IdentityTile extends StatelessWidget {
  const _IdentityTile({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Card(child: ListTile(title: Text(label), subtitle: SelectableText(value)));
}
