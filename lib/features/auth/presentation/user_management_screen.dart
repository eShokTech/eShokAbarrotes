import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
    final created = await context.push<bool>('/usuarios/nuevo');
    if (created != true || !mounted) return;
    setState(() {
      usersFuture = ref.read(userRepositoryProvider).listUsers();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Usuario creado correctamente.')),
    );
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
              trailing: user.role == UserRole.administrator.name
                ? const Chip(label: Text('Administrador'))
                : Switch(value: user.isActive, onChanged: (_) => toggleUserActive(user)),
            );
          },
        );
      },
    ),
  );
}
