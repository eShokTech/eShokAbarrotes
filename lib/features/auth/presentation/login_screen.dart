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
  final _pin = TextEditingController();
  Future<List<AppUser>>? _usersFuture;
  AppUser? _selectedUser;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _selectUser() async {
    if (_busy) {
      return;
    }
    _usersFuture ??= ref.read(userRepositoryProvider).listActiveUsers();

    final selected = await showModalBottomSheet<AppUser>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: FutureBuilder<List<AppUser>>(
            future: _usersFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 180,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return SizedBox(
                  height: 180,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No pudimos cargar los usuarios.'),
                        TextButton(
                          onPressed: () {
                            setState(() => _usersFuture = null);
                            Navigator.pop(sheetContext);
                          },
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final users = snapshot.data ?? const <AppUser>[];
              if (users.isEmpty) {
                return const SizedBox(
                  height: 140,
                  child: Center(child: Text('No hay usuarios activos.')),
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Seleccionar usuario',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: users.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final user = users[index];
                        final isSelected = _selectedUser?.id == user.id;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            child: Text(user.displayName.trim().isEmpty
                                ? '?'
                                : user.displayName.trim().substring(0, 1).toUpperCase()),
                          ),
                          title: Text(user.displayName),
                          subtitle: Text(UserRole.fromStorage(user.role).label),
                          trailing: isSelected
                              ? const Icon(Icons.check_circle, color: Color(0xFF6C4AB6))
                              : null,
                          onTap: () => Navigator.pop(sheetContext, user),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    if (selected != null && mounted) {
      setState(() {
        _selectedUser = selected;
        _pin.clear();
        _error = null;
      });
    }
  }

  Future<void> _login() async {
    if (_busy) return;
    final user = _selectedUser;
    if (user == null) {
      setState(() => _error = 'Selecciona tu usuario.');
      return;
    }
    if (_pin.text.length != 6) {
      setState(() => _error = 'Escribe tu PIN de 6 números.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final authenticated = await ref
          .read(userRepositoryProvider)
          .authenticatePin(user.username, _pin.text);
      if (authenticated == null) throw const InvalidCredentialsException();
      if (mounted) {
        ref.read(authSessionProvider).signIn(authenticated);
      }
    } on UserLockedException catch (exception) {
      if (mounted) {
        final time = TimeOfDay.fromDateTime(exception.until.toLocal());
        setState(() => _error = 'Acceso bloqueado hasta ${time.format(context)}');
      }
    } on InvalidCredentialsException {
      if (mounted) {
        setState(() => _error = 'PIN incorrecto.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No pudimos validar el acceso. Inténtalo de nuevo.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _biometric() async {
    if (_busy) return;
    final user = _selectedUser;
    if (user == null ||
        !UserRole.fromStorage(user.role).canUseBiometrics ||
        !user.isActive ||
        !user.biometricEnabled) {
      setState(() => _error = 'La biometría solo está habilitada para el Administrador.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final accepted = await LocalAuthentication().authenticate(
        localizedReason: 'Confirma tu identidad para entrar a eShokAbarrotes',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (accepted && mounted) {
        ref.read(authSessionProvider).signIn(user);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No fue posible validar la biometría. Usa tu PIN.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _selectedUser;
    final canUseBiometrics = user != null &&
        UserRole.fromStorage(user.role).canUseBiometrics &&
        user.biometricEnabled;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              children: [
                const Icon(Icons.storefront_rounded, size: 38),
                const SizedBox(height: 12),
                const Text(
                  'Iniciar sesión',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _selectUser,
                  icon: const Icon(Icons.person_outline),
                  label: Text(
                    user == null
                        ? 'Seleccionar usuario'
                        : '${user.displayName} · Cambiar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                    alignment: Alignment.centerLeft,
                  ),
                ),
                if (user != null) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _pin,
                    enabled: !_busy,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    maxLength: 6,
                    onSubmitted: (_) => _login(),
                    decoration: const InputDecoration(
                      labelText: 'PIN de 6 números',
                      border: OutlineInputBorder(),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _busy ? null : _login,
                    child: Text(_busy ? 'Validando...' : 'Entrar'),
                  ),
                  if (canUseBiometrics) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _biometric,
                      icon: const Icon(Icons.fingerprint),
                      label: const Text('Usar biometría'),
                    ),
                  ],
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
