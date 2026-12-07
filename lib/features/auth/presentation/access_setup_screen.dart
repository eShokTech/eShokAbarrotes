import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_startup_state.dart';
import '../../../core/logging/app_logger.dart';

import '../data/user_repository.dart';
import '../domain/auth_policy.dart';
import '../providers/auth_providers.dart';

class AccessSetupScreen extends ConsumerStatefulWidget {
  const AccessSetupScreen({super.key});
  @override
  ConsumerState<AccessSetupScreen> createState() => _AccessSetupScreenState();
}

class _AccessSetupScreenState extends ConsumerState<AccessSetupScreen> {
  final name = TextEditingController();
  final pin = TextEditingController();
  bool saving = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    pin.dispose();
    super.dispose();
  }

  Future<void> createAdministrator() async {
    setState(() { saving = true; error = null; });
    try {
      final user = await ref.read(userRepositoryProvider).createUser(
        displayName: name.text,
        pin: pin.text,
        role: UserRole.administrator,
      );
      if (!mounted) return;
      // La transacción del usuario ya terminó. Autentica y navega explícitamente al inicio.
      ref.read(authSessionProvider).signIn(user);
      ref.invalidate(appStartupStateProvider);
      AppLogger.info('onboarding: Administrador creado y autenticado; abrir Inicio');
      if (mounted) context.go('/');
    } catch (exception) {
      if (mounted) {
        setState(() {
          error = exception is UserValidationException ? exception.message : 'No pudimos crear el Administrador.';
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Configurar acceso')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.admin_panel_settings_outlined, size: 52),
            Text('Crea la cuenta del Administrador', style: Theme.of(context).textTheme.headlineSmall),
            const Text('El nombre de usuario se genera automáticamente. El acceso se protege con un PIN de seis números.'),
            const SizedBox(height: 20),
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Nombre visible')),
            TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(labelText: 'PIN de acceso (6 números)')),
            if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 16),
            FilledButton(onPressed: saving ? null : createAdministrator, child: Text(saving ? 'Creando cuenta...' : 'Crear Administrador')),
          ],
        ),
      ),
    ),
  );
}
