import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';
import '../data/user_repository.dart';
import '../domain/auth_policy.dart';
import '../providers/auth_providers.dart';

class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({super.key});
  @override
  ConsumerState<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  late Future<List<AppUser>> usersFuture;

  @override
  void initState() {
    super.initState();
    usersFuture = ref.read(userRepositoryProvider).listUsers();
  }

  Future<void> addUser() async {
    final name = TextEditingController();
    final pin = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var role = UserRole.cashier;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Nuevo usuario'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Nombre visible'),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Escribe el nombre del usuario' : null,
                ),
                TextFormField(
                  controller: pin,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(labelText: 'PIN de 6 números'),
                  validator: (value) => value == null || !isValidPin(value) ? 'El PIN debe tener seis números' : null,
                ),
                DropdownButtonFormField<UserRole>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  items: UserRole.values.where((item) => item != UserRole.owner).map((item) => DropdownMenuItem(value: item, child: Text(item.label))).toList(),
                  onChanged: (value) => setDialogState(() => role = value ?? role),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Crear usuario'),
            ),
          ],
        ),
      ),
    );

    if (accepted == true && mounted) {
      try {
        final created = await ref.read(userRepositoryProvider).createUser(
          displayName: name.text,
          pin: pin.text,
          role: role,
          actorUserId: ref.read(authSessionProvider).userId,
        );
        setState(() => usersFuture = ref.read(userRepositoryProvider).listUsers());
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Usuario creado: @${created.username}')));
        }
      } catch (exception) {
        if (mounted) {
          final message = exception is UserValidationException ? exception.message : 'No se pudo crear el usuario.';
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        }
      }
    }
    name.dispose();
    pin.dispose();
  }

  Future<void> toggleUserActive(AppUser user) async {
    try {
      await ref.read(userRepositoryProvider).setActive(
        user.id,
        !user.isActive,
        actorUserId: ref.read(authSessionProvider).userId,
      );
      setState(() => usersFuture = ref.read(userRepositoryProvider).listUsers());
    } catch (exception) {
      if (mounted) {
        final message = exception is UserValidationException ? exception.message : 'No se pudo actualizar el usuario.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Usuarios y permisos')),
    floatingActionButton: FloatingActionButton.extended(onPressed: addUser, icon: const Icon(Icons.person_add_alt_1), label: const Text('Nuevo usuario')),
    body: FutureBuilder<List<AppUser>>(
      future: usersFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final users = snapshot.data!;
        if (users.isEmpty) {
          return const Center(child: Text('Todavía no hay usuarios.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          separatorBuilder: (context, index) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final user = users[index];
            final role = UserRole.fromStorage(user.role);
            return ListTile(
              leading: CircleAvatar(child: Text(user.displayName.characters.first.toUpperCase())),
              title: Text(user.displayName),
              subtitle: Text('@${user.username} · ${role.label}'),
              trailing: user.role == UserRole.owner.name
                ? const Chip(label: Text('Propietario'))
                : Switch(value: user.isActive, onChanged: (_) => toggleUserActive(user)),
            );
          },
        );
      },
    ),
  );
}
