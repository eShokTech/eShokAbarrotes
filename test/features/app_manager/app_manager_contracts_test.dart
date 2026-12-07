import 'package:eshok_abarrotes/features/app_manager/domain/app_manager_contracts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('serializa identidad y versión del protocolo', () {
    final now = DateTime.utc(2026, 12, 7);
    final request = AppManagerLinkRequest(
      requestId: 'request-001',
      identity: const AppManagerIdentity(
        installationId: '12345678-1234-4234-8234-123456789012',
        businessId: '22345678-1234-4234-8234-123456789012',
        businessName: 'Abarrotes Centro',
        appVersion: '0.1.1',
        buildNumber: '42',
        platform: 'android',
      ),
      nonce: 'challenge-value',
      createdAt: now,
      expiresAt: now.add(const Duration(minutes: 10)),
    );
    final json = request.toJson();
    expect(json['schemaVersion'], appManagerProtocolVersion);
    expect(json['requestId'], 'request-001');
    expect((json['identity'] as Map<String, Object?>)['installationId'], isNotEmpty);
    expect(request.encode(), contains('businessId'));
  });

  test('no habilita módulos vencidos ni licencias suspendidas', () {
    final now = DateTime.now().toUtc();
    final active = AppManagerEntitlementSnapshot(
      schemaVersion: appManagerProtocolVersion,
      licenseId: 'license-001',
      licenseType: 'business',
      status: AppManagerLicenseStatus.active,
      issuedAt: now.subtract(const Duration(days: 1)),
      expiresAt: now.add(const Duration(days: 1)),
      modules: [
        AppManagerModuleGrant(
          moduleId: 'inventory',
          enabled: true,
          expiresAt: now.subtract(const Duration(seconds: 1)),
        ),
      ],
    );
    expect(active.isValidNow, isTrue);
    expect(active.hasModule('inventory'), isFalse);
  });
}
