import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/local/app_database.dart';
import '../data/user_repository.dart';
import '../domain/auth_policy.dart';
import '../providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final pin = TextEditingController();
  late Future<List<AppUser>> usersFuture;
  AppUser? selectedUser;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    usersFuture = ref.read(userRepositoryProvider).listActiveUsers();
  }

  @override
  void dispose() {
    pin.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (busy) {
      return;
    }
    final user = selectedUser;
    if (user == null) {
      setState(() => error = 'Selecciona tu usuario para continuar.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      final authenticated = await ref.read(userRepositoryProvider).authenticatePin(user.username, pin.text);
      if (authenticated == null) {
        throw const InvalidCredentialsException();
      }
      ref.read(authSessionProvider).signIn(authenticated);
    } on UserLockedException catch (exception) {
      if (mounted) {
        final time = TimeOfDay.fromDateTime(exception.until.toLocal());
        setState(() => error = 'Acceso bloqueado hasta ${time.format(context)}');
      }
    } on InvalidCredentialsException {
      if (mounted) {
        setState(() => error = 'PIN incorrecto.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'No pudimos validar el acceso. Inténtalo de nuevo.');
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> biometric() async {
    if (busy) {
      return;
    }
    final user = selectedUser;
    if (user == null || !UserRole.fromStorage(user.role).canUseBiometrics || !user.isActive || !user.biometricEnabled) {
      setState(() => error = 'La biometría solo está habilitada para el Administrador.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      final accepted = await LocalAuthentication().authenticate(
        localizedReason: 'Confirma tu identidad para entrar a eShokAbarrotes',
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
      if (accepted) {
        ref.read(authSessionProvider).signIn(user);
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'No fue posible validar la biometría. Usa tu PIN.');
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: FutureBuilder<List<AppUser>>(
            future: usersFuture,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final users = snapshot.data!;
              return ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(24),
                children: [
                  const Icon(Icons.storefront_rounded, size: 56),
                  Text('Bienvenido', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                  const Text('Selecciona tu usuario para continuar.', textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  for (final user in users)
                    Card(
                      color: selectedUser?.id == user.id ? Theme.of(context).colorScheme.secondaryContainer : null,
                      child: ListTile(
                        selected: selectedUser?.id == user.id,
                        leading: CircleAvatar(child: Text(user.displayName.characters.first.toUpperCase())),
                        title: Text(user.displayName),
                        subtitle: Text('@${user.username} · ${UserRole.fromStorage(user.role).label}'),
                        trailing: selectedUser?.id == user.id ? const Icon(Icons.check_circle) : const Icon(Icons.radio_button_unchecked),
                        onTap: busy ? null : () => setState(() { selectedUser = user; pin.clear(); error = null; }),
                      ),
                    ),
                  if (selectedUser != null) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: pin,
                      enabled: !busy,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration: const InputDecoration(labelText: 'PIN de 6 números', border: OutlineInputBorder()),
                      onSubmitted: (_) => login(),
                    ),
                    if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: busy ? null : login, child: Text(busy ? 'Validando...' : 'Iniciar sesión')),
                    if (UserRole.fromStorage(selectedUser!.role).canUseBiometrics && selectedUser!.biometricEnabled) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(onPressed: busy ? null : biometric, icon: const Icon(Icons.fingerprint), label: const Text('Usar biometría')),
                    ],
                  ],
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
