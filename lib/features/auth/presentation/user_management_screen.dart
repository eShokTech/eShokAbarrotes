import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';

import '../data/user_repository.dart';
import '../domain/auth_policy.dart';
import '../providers/auth_providers.dart';

class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({super.key});

  @override
  ConsumerState<UserManagementScreen> createState() =>
      _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  Future<void> addUser() async {
    final name = TextEditingController();
    final username = TextEditingController();
    final password = TextEditingController();
    final pin = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var role = UserRole.cashier;

    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Nuevo usuario'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: name,
                        decoration: const InputDecoration(labelText: 'Nombre'),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Campo obligatorio';
                          }
                          return null;
                        },
                      ),
                      TextFormField(
                        controller: username,
                        decoration: const InputDecoration(labelText: 'Usuario'),
                        validator: (value) {
                          if (value == null || !isValidUsername(value)) {
                            return 'Usuario inválido';
                          }
                          return null;
                        },
                      ),
                      TextFormField(
                        controller: password,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Contraseña (10 caracteres mínimo)',
                        ),
                        validator: (value) {
                          if (value == null || !isValidPassword(value)) {
                            return 'Contraseña demasiado corta';
                          }
                          return null;
                        },
                      ),
                      TextFormField(
                        controller: pin,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: const InputDecoration(
                          labelText: 'PIN (6 números)',
                        ),
                        validator: (value) {
                          if (value == null || !isValidPin(value)) {
                            return 'PIN inválido';
                          }
                          return null;
                        },
                      ),
                      DropdownButtonFormField<UserRole>(
                        initialValue: role,
                        decoration: const InputDecoration(labelText: 'Rol'),
                        items: UserRole.values
                            .where((item) => item != UserRole.owner)
                            .map(
                              (item) => DropdownMenuItem(
                                value: item,
                                child: Text(item.label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          setDialogState(() {
                            role = value ?? role;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.pop(dialogContext, true);
                    }
                  },
                  child: const Text('Crear'),
                ),
              ],
            );
          },
        );
      },
    );

    if (accepted == true && mounted) {
      try {
        await ref.read(userRepositoryProvider).createUser(
              displayName: name.text,
              username: username.text,
              password: password.text,
              pin: pin.text,
              role: role,
              actorUserId: ref.read(authSessionProvider).userId,
            );

        setState(() {});
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Usuario creado.')),
          );
        }
      } catch (exception) {
        if (mounted) {
          final message = exception is UserValidationException
              ? exception.message
              : 'No se pudo crear el usuario.';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
          );
        }
      }
    }

    name.dispose();
    username.dispose();
    password.dispose();
    pin.dispose();
  }

  Future<void> toggleBiometric() async {
    final userId = ref.read(authSessionProvider).userId;
    if (userId == null) {
      return;
    }

    try {
      final repository = ref.read(userRepositoryProvider);
      final user = await repository.findById(userId);
      if (user == null) {
        return;
      }

      if (user.biometricEnabled) {
        await repository.setBiometricEnabled(userId, false);
      } else {
        final authentication = LocalAuthentication();
        final supportsBiometrics =
            await authentication.canCheckBiometrics &&
            await authentication.isDeviceSupported();

        if (!supportsBiometrics) {
          throw const UserValidationException(
            'Este dispositivo no tiene biometría disponible.',
          );
        }

        final accepted = await authentication.authenticate(
          localizedReason:
              'Confirma tu identidad para activar el acceso biométrico',
          options: const AuthenticationOptions(
            biometricOnly: true,
            stickyAuth: true,
          ),
        );

        if (accepted) {
          await repository.setBiometricEnabled(userId, true);
        }
      }

      if (mounted) {
        setState(() {});
      }
    } catch (exception) {
      if (mounted) {
        final message = exception is UserValidationException
            ? exception.message
            : 'No se pudo cambiar la biometría.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    }
  }

  Future<void> toggleUserActive(AppUser user) async {
    try {
      await ref.read(userRepositoryProvider).setActive(
            user.id,
            !user.isActive,
            actorUserId: ref.read(authSessionProvider).userId,
          );
      setState(() {});
    } catch (exception) {
      if (mounted) {
        final message = exception is UserValidationException
            ? exception.message
            : 'No se pudo actualizar el usuario.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios y permisos'),
        actions: [
          IconButton(
            tooltip: 'Activar o desactivar biometría de mi cuenta',
            onPressed: toggleBiometric,
            icon: const Icon(Icons.fingerprint),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addUser,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Nuevo usuario'),
      ),
      body: FutureBuilder<List<AppUser>>(
        future: ref.read(userRepositoryProvider).listUsers(),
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
              final subtitle = '@${user.username} · ${role.label}';

              return ListTile(
                leading: CircleAvatar(
                  child: Text(user.displayName.characters.first.toUpperCase()),
                ),
                title: Text(user.displayName),
                subtitle: Text(subtitle),
                trailing: user.role == UserRole.owner.name
                    ? const Chip(label: Text('Propietario'))
                    : Switch(
                        value: user.isActive,
                        onChanged: (_) => toggleUserActive(user),
                      ),
              );
            },
          );
        },
      ),
    );
  }
}
