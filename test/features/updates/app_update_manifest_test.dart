import 'package:eshok_abarrotes/features/updates/domain/app_update_manifest.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> validManifest({String applicationId = 'com.eshoktech.eshok_abarrotes', String channel = 'development', String sha256 = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', String version = '0.1.0.001'}) => {
    'schemaVersion': 1, 'applicationId': applicationId, 'version': version, 'versionCode': 42,
    'channel': channel, 'minSupportedVersionCode': 1,
    'apkUrl': 'https://github.com/eShokTech/eShokAbarrotes/releases/download/dev-42/eshok-abarrotes.apk',
    'sha256': sha256, 'sizeBytes': 1024, 'releaseNotes': 'Mejoras y correcciones.',
    'publishedAt': '2026-12-06T12:00:00Z',
  };
  test('acepta versión propia de cuatro bloques y compara por versionCode', () {
    final m = AppUpdateManifest.fromJson(validManifest(), expectedApplicationId: 'com.eshoktech.eshok_abarrotes', expectedChannel: 'development');
    expect(m.version, '0.1.0.001'); expect(m.versionCode, 42);
    expect(m.isNewerThan(41), isTrue); expect(m.isNewerThan(42), isFalse);
  });
  test('rechaza versiones fuera del patrón X.Y.Z.NNN', () {
    for (final v in ['0.1.0', '0.1.0.1', '0.1.0.0001', '0.1.0.001-beta']) {
      expect(() => AppUpdateManifest.fromJson(validManifest(version: v), expectedApplicationId: 'com.eshoktech.eshok_abarrotes', expectedChannel: 'development'), throwsFormatException);
    }
  });
  test('rechaza otra aplicación', () => expect(() => AppUpdateManifest.fromJson(validManifest(applicationId: 'com.otro.paquete'), expectedApplicationId: 'com.eshoktech.eshok_abarrotes', expectedChannel: 'development'), throwsFormatException));
  test('rechaza canal distinto', () => expect(() => AppUpdateManifest.fromJson(validManifest(channel: 'stable'), expectedApplicationId: 'com.eshoktech.eshok_abarrotes', expectedChannel: 'development'), throwsFormatException));
  test('rechaza hash incompleto', () => expect(() => AppUpdateManifest.fromJson(validManifest(sha256: 'abc'), expectedApplicationId: 'com.eshoktech.eshok_abarrotes', expectedChannel: 'development'), throwsFormatException));
  test('rechaza URL que no sea GitHub Releases HTTPS', () {
    final json = validManifest()..['apkUrl'] = 'http://example.com/app.apk';
    expect(() => AppUpdateManifest.fromJson(json, expectedApplicationId: 'com.eshoktech.eshok_abarrotes', expectedChannel: 'development'), throwsFormatException);
  });
}
