import 'dart:convert';

const appManagerProtocolVersion = 1;

enum AppManagerLinkStatus { notLinked, pending, linked, revoked, error }
enum AppManagerLicenseStatus { unknown, active, expired, suspended, revoked }

class AppManagerIdentity {
  const AppManagerIdentity({required this.installationId, required this.businessId, required this.businessName, required this.appVersion, required this.buildNumber, required this.platform});
  final String installationId;
  final String businessId;
  final String businessName;
  final String appVersion;
  final String buildNumber;
  final String platform;
  Map<String, Object?> toJson() => {
    'protocolVersion': appManagerProtocolVersion,
    'installationId': installationId,
    'businessId': businessId,
    'businessName': businessName,
    'appVersion': appVersion,
    'buildNumber': buildNumber,
    'platform': platform,
  };
}

class AppManagerLinkRequest {
  const AppManagerLinkRequest({required this.requestId, required this.identity, required this.nonce, required this.createdAt, required this.expiresAt});
  final String requestId;
  final AppManagerIdentity identity;
  final String nonce;
  final DateTime createdAt;
  final DateTime expiresAt;
  bool get isExpired => !DateTime.now().toUtc().isBefore(expiresAt);
  Map<String, Object?> toJson() => {
    'schemaVersion': appManagerProtocolVersion,
    'requestId': requestId,
    'identity': identity.toJson(),
    'nonce': nonce,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'expiresAt': expiresAt.toUtc().toIso8601String(),
  };
  String encode() => jsonEncode(toJson());
}

class AppManagerLinkApproval {
  const AppManagerLinkApproval({required this.requestId, required this.managerInstanceId, required this.linkedAt, required this.approvalId, required this.managerKeyId});
  final String requestId;
  final String managerInstanceId;
  final DateTime linkedAt;
  final String approvalId;
  final String managerKeyId;
}

class AppManagerModuleGrant {
  const AppManagerModuleGrant({required this.moduleId, required this.enabled, this.expiresAt, this.source = 'license'});
  final String moduleId;
  final bool enabled;
  final DateTime? expiresAt;
  final String source;
  bool get isCurrentlyEnabled => enabled && (expiresAt == null || expiresAt!.isAfter(DateTime.now().toUtc()));
}

class AppManagerEntitlementSnapshot {
  const AppManagerEntitlementSnapshot({required this.schemaVersion, required this.licenseId, required this.licenseType, required this.status, required this.issuedAt, required this.modules, this.expiresAt, this.supportUntil});
  final int schemaVersion;
  final String licenseId;
  final String licenseType;
  final AppManagerLicenseStatus status;
  final DateTime issuedAt;
  final DateTime? expiresAt;
  final DateTime? supportUntil;
  final List<AppManagerModuleGrant> modules;
  bool get isValidNow => schemaVersion == appManagerProtocolVersion && status == AppManagerLicenseStatus.active && (expiresAt == null || expiresAt!.isAfter(DateTime.now().toUtc()));
  bool hasModule(String moduleId) => isValidNow && modules.any((grant) => grant.moduleId == moduleId && grant.isCurrentlyEnabled);
}

class AppManagerDeviceRegistration {
  const AppManagerDeviceRegistration({required this.deviceId, required this.installationId, required this.registeredAt, required this.deviceLabel, required this.platform});
  final String deviceId;
  final String installationId;
  final DateTime registeredAt;
  final String deviceLabel;
  final String platform;
}

class AppManagerGatewayException implements Exception {
  const AppManagerGatewayException(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => 'AppManagerGatewayException($code): $message';
}

/// Contrato de transporte; el adaptador remoto se implementará al conectar
/// con el servicio real. La tienda no depende de este contrato para operar.
abstract interface class AppManagerGateway {
  Future<AppManagerLinkApproval> completeLink(AppManagerLinkRequest request);
  Future<AppManagerEntitlementSnapshot> fetchEntitlements(String installationId);
  Future<void> unlink(String installationId);
}
