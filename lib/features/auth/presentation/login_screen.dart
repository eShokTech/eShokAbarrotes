import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../data/user_repository.dart';
import '../providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final username = TextEditingController();
  final secret = TextEditingController();

  bool usePin = true;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    username.dispose();
    secret.dispose();
    super.dispose();
  }

  Future<void> login() async {
    setState(() {
      busy = true;
      error = null;
    });

    try {
      final repository = ref.read(userRepositoryProvider);
      final user = usePin
          ? await repository.authenticatePin(username.text, secret.text)
          : await repository.authenticatePassword(username.text, secret.text);

      if (user == null) {
        throw const InvalidCredentialsException();
      }

      ref.read(authSessionProvider).signIn(user);
    } on UserLockedException catch (exception) {
      final time = TimeOfDay.fromDateTime(exception.until.toLocal());
      setState(() {
        error = 'Acceso bloqueado hasta ${time.format(context)}';
      });
    } on InvalidCredentialsException {
      setState(() {
        error = 'Usuario o clave incorrectos.';
      });
    } catch (_) {
      setState(() {
        error = 'No pudimos validar el acceso. Inténtalo de nuevo.';
      });
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Future<void> biometric() async {
    setState(() {
      busy = true;
      error = null;
    });

    try {
      final user = await ref
          .read(userRepositoryProvider)
          .findByUsername(username.text);

      if (user == null || !user.isActive || !user.biometricEnabled) {
        setState(() {
          error = 'La biometría no está habilitada para este usuario.';
        });
        return;
      }

      final authenticated = await LocalAuthentication().authenticate(
        localizedReason:
            'Confirma tu identidad para entrar a eShokAbarrotes',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

      if (authenticated) {
        ref.read(authSessionProvider).signIn(user);
      }
    } catch (_) {
      setState(() {
        error = 'No fue posible validar la biometría. Usa tu PIN o contraseña.';
      });
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                const Icon(Icons.storefront_rounded, size: 56),
                Text(
                  'Bienvenido',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Text(
                  'Inicia sesión para continuar',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: username,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Usuario'),
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('PIN')),
                    ButtonSegment(value: false, label: Text('Contraseña')),
                  ],
                  selected: {usePin},
                  onSelectionChanged: (selection) {
                    setState(() {
                      usePin = selection.first;
                      secret.clear();
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: secret,
                  obscureText: true,
                  keyboardType: usePin
                      ? TextInputType.number
                      : TextInputType.visiblePassword,
                  maxLength: usePin ? 6 : null,
                  decoration: InputDecoration(
                    labelText: usePin ? 'PIN de 6 números' : 'Contraseña',
                  ),
                  onSubmitted: (_) => login(),
                ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: busy ? null : login,
                  child: Text(busy ? 'Validando...' : 'Iniciar sesión'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: busy ? null : biometric,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Usar biometría'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
