import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
const passwordIterations = 120000;
enum UserRole { owner, administrator, cashier, inventory, viewer;
  String get label => switch (this) { owner => 'Propietario', administrator => 'Administrador', cashier => 'Cajero', inventory => 'Inventario', viewer => 'Consulta' };
  static UserRole fromStorage(String value) => UserRole.values.firstWhere((r) => r.name == value, orElse: () => UserRole.viewer);
}
enum AppPermission { manageUsers, manageSettings, sell, manageInventory, viewReports }
const rolePermissions = <UserRole, Set<AppPermission>>{
 UserRole.owner: {AppPermission.manageUsers, AppPermission.manageSettings, AppPermission.sell, AppPermission.manageInventory, AppPermission.viewReports},
 UserRole.administrator: {AppPermission.manageUsers, AppPermission.manageSettings, AppPermission.sell, AppPermission.manageInventory, AppPermission.viewReports},
 UserRole.cashier: {AppPermission.sell}, UserRole.inventory: {AppPermission.manageInventory}, UserRole.viewer: {AppPermission.viewReports},
};
bool hasPermission(UserRole role, AppPermission permission) => rolePermissions[role]!.contains(permission);
String normalizeUsername(String value) => value.trim().toLowerCase();
bool isValidUsername(String value) => RegExp(r'^[a-z0-9._-]{3,40}$').hasMatch(normalizeUsername(value));
bool isValidPin(String value) => RegExp(r'^\d{6}$').hasMatch(value);
bool isValidPassword(String value) => value.length >= 10;
String createSalt() { final random = Random.secure(); return base64UrlEncode(List<int>.generate(16, (_) => random.nextInt(256))); }
String derivePasswordHash(String secret, String salt) {
 final hmac = Hmac(sha256, utf8.encode(secret));
 var block = hmac.convert([...base64Url.decode(salt), 0, 0, 0, 1]).bytes;
 final output = List<int>.from(block);
 for (var i = 1; i < passwordIterations; i++) { block = hmac.convert(block).bytes; for (var j = 0; j < output.length; j++) { output[j] ^= block[j]; } }
 return base64UrlEncode(output);
}
bool constantTimeEquals(String a, String b) {
 final x = utf8.encode(a), y = utf8.encode(b); var diff = x.length ^ y.length;
 for (var i = 0; i < max(x.length, y.length); i++) { diff |= (i < x.length ? x[i] : 0) ^ (i < y.length ? y[i] : 0); }
 return diff == 0;
}
