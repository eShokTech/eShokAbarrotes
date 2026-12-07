import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../data/local/app_database.dart';
import '../domain/auth_policy.dart';

class UserRepository {
  UserRepository(this.db);

  final AppDatabase db;
  static const _uuid = Uuid();

  Future<int> countUsers() async {
    final users = await db.select(db.appUsers).get();
    return users.length;
  }

  Future<List<AppUser>> listUsers() {
    return (db.select(db.appUsers)
          ..orderBy([(user) => OrderingTerm.asc(user.displayName)]))
        .get();
  }

  Future<AppUser?> findByUsername(String name) {
    return (db.select(db.appUsers)
          ..where((user) => user.username.equals(normalizeUsername(name))))
        .getSingleOrNull();
  }

  Future<AppUser?> findById(String id) {
    return (db.select(db.appUsers)..where((user) => user.id.equals(id)))
        .getSingleOrNull();
  }

  Future<AppUser> createUser({
    required String displayName,
    required String username,
    required String password,
    required String pin,
    required UserRole role,
    String? actorUserId,
  }) async {
    final name = displayName.trim();
    final normalizedUsername = normalizeUsername(username);

    if (name.isEmpty || name.length > 100) {
      throw const UserValidationException('Escribe un nombre válido.');
    }
    if (!isValidUsername(normalizedUsername)) {
      throw const UserValidationException(
        'Usuario inválido. Usa de 3 a 40 caracteres: letras, números, punto, guion o guion bajo.',
      );
    }
    if (!isValidPassword(password)) {
      throw const UserValidationException(
        'La contraseña debe tener al menos 10 caracteres.',
      );
    }
    if (!isValidPin(pin)) {
      throw const UserValidationException(
        'El PIN debe contener exactamente 6 números.',
      );
    }
    if (role == UserRole.owner && await countUsers() > 0) {
      throw const UserValidationException(
        'Solo puede existir un propietario principal.',
      );
    }
    if (await findByUsername(normalizedUsername) != null) {
      throw const UserValidationException(
        'Ese nombre de usuario ya existe.',
      );
    }

    final now = DateTime.now().toUtc();
    final id = _uuid.v4();
    final passwordSalt = createSalt();
    final pinSalt = createSalt();

    await db.transaction(() async {
      await db.into(db.appUsers).insert(
            AppUsersCompanion.insert(
              id: id,
              displayName: name,
              username: normalizedUsername,
              passwordSalt: passwordSalt,
              passwordHash: derivePasswordHash(password, passwordSalt),
              pinSalt: pinSalt,
              pinHash: derivePasswordHash(pin, pinSalt),
              role: role.name,
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _audit(
        actorUserId,
        id,
        'user_created',
        'Rol: ${role.label}',
      );
    });

    return (await findById(id))!;
  }

  Future<AppUser?> authenticatePassword(
    String username,
    String password,
  ) {
    return _authenticate(username, password, usePin: false);
  }

  Future<AppUser?> authenticatePin(String username, String pin) {
    return _authenticate(username, pin, usePin: true);
  }

  Future<AppUser?> _authenticate(
    String username,
    String secret, {
    required bool usePin,
  }) async {
    final user = await findByUsername(username);
    if (user == null || !user.isActive) {
      throw const InvalidCredentialsException();
    }

    final now = DateTime.now().toUtc();
    final lockedUntil = user.lockedUntil;
    if (lockedUntil != null && lockedUntil.isAfter(now)) {
      throw UserLockedException(lockedUntil);
    }

    final salt = usePin ? user.pinSalt : user.passwordSalt;
    final expectedHash = usePin ? user.pinHash : user.passwordHash;
    final actualHash = derivePasswordHash(secret, salt);

    if (!constantTimeEquals(actualHash, expectedHash)) {
      final attempts = user.failedAttempts + 1;
      final newLock = attempts >= 5
          ? now.add(const Duration(minutes: 5))
          : null;

      await (db.update(db.appUsers)
            ..where((row) => row.id.equals(user.id)))
          .write(
        AppUsersCompanion(
          failedAttempts: Value(newLock == null ? attempts : 0),
          lockedUntil: Value(newLock),
          updatedAt: Value(now),
        ),
      );

      throw const InvalidCredentialsException();
    }

    await (db.update(db.appUsers)
          ..where((row) => row.id.equals(user.id)))
        .write(
      AppUsersCompanion(
        failedAttempts: const Value(0),
        lockedUntil: const Value(null),
        lastLoginAt: Value(now),
        updatedAt: Value(now),
      ),
    );

    return findById(user.id);
  }

  Future<void> setBiometricEnabled(String id, bool enabled) async {
    await (db.update(db.appUsers)..where((row) => row.id.equals(id))).write(
      AppUsersCompanion(
        biometricEnabled: Value(enabled),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> setActive(
    String id,
    bool active, {
    String? actorUserId,
  }) async {
    final user = await findById(id);
    if (user == null) {
      throw const UserValidationException('El usuario no existe.');
    }
    if (user.role == UserRole.owner.name && !active) {
      throw const UserValidationException(
        'No se puede desactivar al propietario.',
      );
    }

    final now = DateTime.now().toUtc();
    await db.transaction(() async {
      await (db.update(db.appUsers)..where((row) => row.id.equals(id))).write(
        AppUsersCompanion(
          isActive: Value(active),
          updatedAt: Value(now),
        ),
      );

      await _audit(
        actorUserId,
        id,
        active ? 'user_activated' : 'user_deactivated',
        null,
      );
    });
  }

  Future<void> _audit(
    String? actor,
    String target,
    String action,
    String? details,
  ) async {
    await db.into(db.userAuditLogs).insert(
          UserAuditLogsCompanion.insert(
            id: _uuid.v4(),
            actorUserId: Value(actor),
            targetUserId: Value(target),
            action: action,
            details: Value(details),
            occurredAt: DateTime.now().toUtc(),
          ),
        );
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
