import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

const pinIterations = 120000;

enum UserRole {
  owner, administrator, cashier, inventory, viewer;
  String get label => switch (this) {
    owner => 'Propietario',
    administrator => 'Administrador',
    cashier => 'Cajero',
    inventory => 'Inventario',
    viewer => 'Consulta',
  };
  static UserRole fromStorage(String value) => UserRole.values.firstWhere((role) => role.name == value, orElse: () => UserRole.viewer);
  bool get canUseBiometrics => this == UserRole.owner || this == UserRole.administrator;
}

enum AppPermission { manageUsers, manageSettings, sell, manageInventory, viewReports }

const rolePermissions = <UserRole, Set<AppPermission>>{
  UserRole.owner: {AppPermission.manageUsers, AppPermission.manageSettings, AppPermission.sell, AppPermission.manageInventory, AppPermission.viewReports},
  UserRole.administrator: {AppPermission.manageUsers, AppPermission.manageSettings, AppPermission.sell, AppPermission.manageInventory, AppPermission.viewReports},
  UserRole.cashier: {AppPermission.sell},
  UserRole.inventory: {AppPermission.manageInventory},
  UserRole.viewer: {AppPermission.viewReports},
};

bool hasPermission(UserRole role, AppPermission permission) => rolePermissions[role]!.contains(permission);
String normalizeUsername(String value) => value.trim().toLowerCase();

String usernameFromDisplayName(String value) {
  const replacements = {'á':'a','é':'e','í':'i','ó':'o','ú':'u','ü':'u','ñ':'n'};
  var normalized = value.trim().toLowerCase();
  for (final entry in replacements.entries) {
    normalized = normalized.replaceAll(entry.key, entry.value);
  }
  normalized = normalized.replaceAll(RegExp(r'[^a-z0-9]+'), '.').replaceAll(RegExp(r'^\.+|\.+$'), '');
  if (normalized.length > 32) {
    normalized = normalized.substring(0, 32).replaceAll(RegExp(r'\.+$'), '');
  }
  return normalized.isEmpty ? 'usuario' : normalized;
}

bool isValidUsername(String value) => RegExp(r'^[a-z0-9._-]{3,40}$').hasMatch(normalizeUsername(value));
bool isValidPin(String value) => RegExp(r'^\d{6}$').hasMatch(value);

String createSalt() {
  final random = Random.secure();
  return base64UrlEncode(List<int>.generate(16, (_) => random.nextInt(256)));
}

String derivePinHash(String pin, String salt) {
  final hmac = Hmac(sha256, utf8.encode(pin));
  var block = hmac.convert([...base64Url.decode(salt), 0, 0, 0, 1]).bytes;
  final output = List<int>.from(block);
  for (var i = 1; i < pinIterations; i++) {
    block = hmac.convert(block).bytes;
    for (var j = 0; j < output.length; j++) { output[j] ^= block[j]; }
  }
  return base64UrlEncode(output);
}

bool constantTimeEquals(String a, String b) {
  final x = utf8.encode(a), y = utf8.encode(b);
  var difference = x.length ^ y.length;
  for (var i = 0; i < max(x.length, y.length); i++) {
    difference |= (i < x.length ? x[i] : 0) ^ (i < y.length ? y[i] : 0);
  }
  return difference == 0;
}
