import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../data/local/app_database.dart';
import '../domain/auth_policy.dart';

class UserRepository {
  UserRepository(this.db);
  final AppDatabase db;
  static const _uuid = Uuid();

  Future<List<AppUser>> listUsers() => (db.select(db.appUsers)..orderBy([(user) => OrderingTerm.asc(user.displayName)])).get();

  Future<List<AppUser>> listActiveUsers() =>
      (db.select(db.appUsers)
            ..where((user) => user.isActive.equals(true))
            ..orderBy([(user) => OrderingTerm.asc(user.displayName)]))
          .get();

  Future<AppUser?> findById(String id) => (db.select(db.appUsers)..where((row) => row.id.equals(id))).getSingleOrNull();

  Future<String> _nextUsername(String displayName) async {
    final base = usernameFromDisplayName(displayName);
    var candidate = base;
    var suffix = 2;
    while (await (db.select(db.appUsers)..where((row) => row.username.equals(candidate))).getSingleOrNull() != null) {
      candidate = '$base.$suffix';
      suffix++;
    }
    return candidate;
  }

  Future<AppUser> createUser({required String displayName, required String pin, required UserRole role, String? actorUserId}) async {
    final name = displayName.trim();
    if (name.isEmpty || name.length > 100) {
      throw const UserValidationException('Escribe un nombre válido.');
    }
    if (!isValidPin(pin)) {
      throw const UserValidationException('El PIN debe contener exactamente 6 números.');
    }
    final username = await _nextUsername(name);
    final now = DateTime.now().toUtc();
    final id = _uuid.v4();
    final salt = createSalt();
    final pinHash = await derivePinHashAsync(pin, salt);

    await db.transaction(() async {
      await db.into(db.appUsers).insert(AppUsersCompanion.insert(
        id: id,
        displayName: name,
        username: username,
        pinSalt: salt,
        pinHash: pinHash,
        role: role.name,
        createdAt: now,
        updatedAt: now,
      ));
      await _audit(actorUserId, id, 'user_created', 'Rol: ${role.label}');
    });
    return (await findById(id))!;
  }

  Future<AppUser?> authenticatePin(String username, String pin) async {
    final user = await (db.select(db.appUsers)..where((row) => row.username.equals(normalizeUsername(username)))).getSingleOrNull();
    if (user == null || !user.isActive) {
      throw const InvalidCredentialsException();
    }
    final now = DateTime.now().toUtc();
    final lockedUntil = user.lockedUntil;
    if (lockedUntil != null && lockedUntil.isAfter(now)) {
      throw UserLockedException(lockedUntil);
    }

    final actualHash = await derivePinHashAsync(pin, user.pinSalt);
    if (!constantTimeEquals(actualHash, user.pinHash)) {
      final attempts = user.failedAttempts + 1;
      final newLock = attempts >= 5 ? now.add(const Duration(minutes: 5)) : null;
      await (db.update(db.appUsers)..where((row) => row.id.equals(user.id))).write(AppUsersCompanion(
        failedAttempts: Value(newLock == null ? attempts : 0),
        lockedUntil: Value(newLock),
        updatedAt: Value(now),
      ));
      throw const InvalidCredentialsException();
    }

    await (db.update(db.appUsers)..where((row) => row.id.equals(user.id))).write(AppUsersCompanion(
      failedAttempts: const Value(0),
      lockedUntil: const Value(null),
      lastLoginAt: Value(now),
      updatedAt: Value(now),
    ));
    return findById(user.id);
  }

  Future<void> setBiometricEnabled(String id, bool enabled, {required String actorUserId}) async {
    final user = await findById(id);
    final actor = await findById(actorUserId);
    if (user == null || !UserRole.fromStorage(user.role).canUseBiometrics || actor == null || actor.id != id || !UserRole.fromStorage(actor.role).canUseBiometrics) {
      throw const UserValidationException('Solo el Administrador puede configurar su propia biometría.');
    }
    await db.transaction(() async {
      await (db.update(db.appUsers)..where((row) => row.id.equals(id))).write(AppUsersCompanion(
        biometricEnabled: Value(enabled),
        updatedAt: Value(DateTime.now().toUtc()),
      ));
      await _audit(actorUserId, id, enabled ? 'admin_biometric_enabled' : 'admin_biometric_disabled', null);
    });
  }

  Future<void> setActive(String id, bool active, {String? actorUserId}) async {
    final user = await findById(id);
    if (user == null) {
      throw const UserValidationException('El usuario no existe.');
    }
    if (user.role == UserRole.administrator.name && !active) {
      final administrators = await (db.select(db.appUsers)..where((row) => row.role.equals(UserRole.administrator.name) & row.isActive.equals(true))).get();
      if (administrators.length <= 1) {
        throw const UserValidationException('No se puede desactivar al único Administrador activo.');
      }
    }
    await db.transaction(() async {
      await (db.update(db.appUsers)..where((row) => row.id.equals(id))).write(AppUsersCompanion(
        isActive: Value(active),
        updatedAt: Value(DateTime.now().toUtc()),
      ));
      await _audit(actorUserId, id, active ? 'user_activated' : 'user_deactivated', null);
    });
  }

  Future<void> _audit(String? actor, String target, String action, String? details) async {
    await db.into(db.userAuditLogs).insert(UserAuditLogsCompanion.insert(
      id: _uuid.v4(),
      actorUserId: Value(actor),
      targetUserId: Value(target),
      action: action,
      details: Value(details),
      occurredAt: DateTime.now().toUtc(),
    ));
  }
}

class UserValidationException implements Exception {
  const UserValidationException(this.message);
  final String message;
}
class InvalidCredentialsException implements Exception {
  const InvalidCredentialsException();
}
class UserLockedException implements Exception {
  const UserLockedException(this.until);
  final DateTime until;
}
