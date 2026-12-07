import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../data/user_repository.dart';
import '../domain/auth_policy.dart';
import '../providers/auth_providers.dart';

class SecuritySettingsScreen extends ConsumerStatefulWidget {
  const SecuritySettingsScreen({super.key});
  @override
  ConsumerState<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends ConsumerState<SecuritySettingsScreen> {
  bool loading = true;
  bool enabled = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = ref.read(authSessionProvider).userId;
    if (id == null) return;
    final user = await ref.read(userRepositoryProvider).findById(id);
    if (!mounted) return;
    setState(() {
      loading = false;
      enabled = user?.biometricEnabled ?? false;
    });
  }

  Future<void> _setBiometric(bool value) async {
    final session = ref.read(authSessionProvider);
    final id = session.userId;
    if (id == null || session.role != UserRole.administrator) {
      setState(() => error = 'La biometría está disponible para la cuenta principal o el Administrador.');
      return;
    }

    final pinController = TextEditingController();
    final confirmedPin = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(value ? 'Activar biometría' : 'Desactivar biometría'),
        content: TextField(
          controller: pinController,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: const InputDecoration(labelText: 'Confirma tu PIN'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, pinController.text), child: const Text('Confirmar')),
        ],
      ),
    );
    if (confirmedPin == null || !mounted) {
      pinController.dispose();
      return;
    }

    setState(() { loading = true; error = null; });
    try {
      final repository = ref.read(userRepositoryProvider);
      final currentUser = await repository.findById(id);
      if (currentUser == null || !UserRole.fromStorage(currentUser.role).canUseBiometrics) {
        throw const UserValidationException('La biometría solo está disponible para el Administrador.');
      }
      await repository.authenticatePin(currentUser.username, confirmedPin);
      if (value) {
        final authentication = LocalAuthentication();
        final supported = await authentication.canCheckBiometrics && await authentication.isDeviceSupported();
        if (!supported) {
          throw const UserValidationException('Este dispositivo no tiene biometría configurada.');
        }
      }
      await repository.setBiometricEnabled(id, value, actorUserId: id);
      if (mounted) setState(() => enabled = value);
    } on InvalidCredentialsException {
      if (mounted) setState(() => error = 'El PIN no es correcto.');
    } catch (exception) {
      if (mounted) {
        setState(() => error = exception is UserValidationException ? exception.message : 'No se pudo actualizar la configuración biométrica.');
      }
    } finally {
      pinController.dispose();
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    final isAdministrator = session.role?.canUseBiometrics ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('Seguridad y acceso')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Icon(Icons.fingerprint, size: 48),
                Text('Acceso biométrico', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                const Text('La biometría está disponible para la cuenta principal y el Administrador. Para cambiar este ajuste se solicita el PIN una sola vez.'),
                if (!isAdministrator)
                  const ListTile(leading: Icon(Icons.lock_outline), title: Text('Disponible solo para la cuenta principal o el Administrador'))
                else
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Permitir acceso con biometría'),
                    subtitle: Text(enabled ? 'Activado' : 'Desactivado'),
                    value: enabled,
                    onChanged: loading ? null : _setBiometric,
                  ),
                if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ),
    );
  }
}
