import 'package:eshok_abarrotes/features/updates/domain/app_update_manifest.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> validManifest({
    String applicationId = 'com.eshoktech.eshok_abarrotes',
    String channel = 'development',
    String sha256 = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
  }) {
    return {
      'schemaVersion': 1,
      'applicationId': applicationId,
      'version': '0.1.2-dev.1',
      'versionCode': 42,
      'channel': channel,
      'minSupportedVersionCode': 1,
      'apkUrl':
          'https://github.com/eShokTech/eShokAbarrotes/releases/download/dev-42/eshok-abarrotes.apk',
      'sha256': sha256,
      'sizeBytes': 1024,
      'releaseNotes': 'Mejoras y correcciones.',
      'publishedAt': '2026-12-06T12:00:00Z',
    };
  }

  test('acepta manifiesto válido del canal seleccionado', () {
    final manifest = AppUpdateManifest.fromJson(
      validManifest(),
      expectedApplicationId: 'com.eshoktech.eshok_abarrotes',
      expectedChannel: 'development',
    );

    expect(manifest.versionCode, 42);
    expect(manifest.isNewerThan(41), isTrue);
    expect(manifest.isNewerThan(42), isFalse);
  });

  test('rechaza manifiesto de otra aplicación', () {
    expect(
      () => AppUpdateManifest.fromJson(
        validManifest(applicationId: 'com.otro.paquete'),
        expectedApplicationId: 'com.eshoktech.eshok_abarrotes',
        expectedChannel: 'development',
      ),
      throwsFormatException,
    );
  });

  test('rechaza un canal distinto al configurado', () {
    expect(
      () => AppUpdateManifest.fromJson(
        validManifest(channel: 'stable'),
        expectedApplicationId: 'com.eshoktech.eshok_abarrotes',
        expectedChannel: 'development',
      ),
      throwsFormatException,
    );
  });

  test('rechaza un hash incompleto', () {
    expect(
      () => AppUpdateManifest.fromJson(
        validManifest(sha256: 'abc'),
        expectedApplicationId: 'com.eshoktech.eshok_abarrotes',
        expectedChannel: 'development',
      ),
      throwsFormatException,
    );
  });

  test('rechaza enlaces que no sean GitHub Releases HTTPS', () {
    final json = validManifest()
      ..['apkUrl'] = 'http://example.com/app.apk';

    expect(
      () => AppUpdateManifest.fromJson(
        json,
        expectedApplicationId: 'com.eshoktech.eshok_abarrotes',
        expectedChannel: 'development',
      ),
      throwsFormatException,
    );
  });
}
