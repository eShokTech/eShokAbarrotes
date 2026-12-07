import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:eshok_abarrotes/features/updates/data/update_service.dart';
import 'package:eshok_abarrotes/features/updates/domain/app_update_manifest.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  AppUpdateManifest manifestFor({
    required int sizeBytes,
    required String hash,
  }) {
    return AppUpdateManifest.fromJson({
      'schemaVersion': 1,
      'applicationId': UpdateService.applicationId,
      'version': '0.1.2-dev.1',
      'versionCode': 42,
      'channel': 'development',
      'minSupportedVersionCode': 1,
      'apkUrl':
          'https://github.com/eShokTech/eShokAbarrotes/releases/download/dev-42/eshok-abarrotes.apk',
      'sha256': hash,
      'sizeBytes': sizeBytes,
      'releaseNotes': 'Prueba.',
      'publishedAt': '2026-12-06T12:00:00Z',
    }, expectedApplicationId: UpdateService.applicationId,
      expectedChannel: 'development');
  }

  test('descarga y verifica SHA-256 antes de aceptar el APK', () async {
    final directory = await Directory.systemTemp.createTemp('eshok-update-test-');
    addTearDown(() => directory.delete(recursive: true));
    final bytes = [1, 2, 3, 4, 5, 6];
    final manifest = manifestFor(
      sizeBytes: bytes.length,
      hash: sha256.convert(bytes).toString(),
    );

    final client = MockClient((request) async => http.Response.bytes(bytes, 200));
    final service = UpdateService(client, temporaryDirectory: directory);
    final file = await service.downloadAndVerify(manifest);

    expect(await file.readAsBytes(), bytes);
    expect(file.path.endsWith('.apk'), isTrue);
    client.close();
  });

  test('elimina una descarga cuando el hash no coincide', () async {
    final directory = await Directory.systemTemp.createTemp('eshok-update-test-');
    addTearDown(() => directory.delete(recursive: true));
    final bytes = [9, 8, 7];
    final manifest = manifestFor(
      sizeBytes: bytes.length,
      hash: List.filled(64, '0').join(),
    );

    final client = MockClient((request) async => http.Response.bytes(bytes, 200));
    final service = UpdateService(client, temporaryDirectory: directory);

    await expectLater(
      service.downloadAndVerify(manifest),
      throwsA(isA<UpdateException>()),
    );
    expect(directory.listSync(), isEmpty);
    client.close();
  });

  test('rechaza una descarga incompleta', () async {
    final directory = await Directory.systemTemp.createTemp('eshok-update-test-');
    addTearDown(() => directory.delete(recursive: true));
    final bytes = [1, 2, 3];
    final manifest = manifestFor(
      sizeBytes: 20,
      hash: sha256.convert(bytes).toString(),
    );

    final client = MockClient((request) async => http.Response.bytes(bytes, 200));
    final service = UpdateService(client, temporaryDirectory: directory);

    await expectLater(
      service.downloadAndVerify(manifest),
      throwsA(isA<UpdateException>()),
    );
    expect(directory.listSync(), isEmpty);
    client.close();
  });
}
