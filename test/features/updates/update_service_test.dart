import 'dart:convert';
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
      'version': '0.1.0.001',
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
  test('elige la version mas nueva aunque GitHub liste primero un release antiguo', () async {
    final releases = [
      {
        'tag_name': 'dev-52',
        'draft': false,
        'prerelease': true,
        'assets': [
          {
            'name': UpdateService.manifestAssetName,
            'browser_download_url':
                'https://github.com/eShokTech/eShokAbarrotes/releases/download/dev-52/eshok-abarrotes-update.json',
          },
        ],
      },
      {
        'tag_name': 'dev-107',
        'draft': false,
        'prerelease': true,
        'assets': [
          {
            'name': UpdateService.manifestAssetName,
            'browser_download_url':
                'https://github.com/eShokTech/eShokAbarrotes/releases/download/dev-107/eshok-abarrotes-update.json',
          },
        ],
      },
    ];

    Map<String, dynamic> updateManifest(int versionCode) => {
      'schemaVersion': 1,
      'applicationId': UpdateService.applicationId,
      'version': '0.1.0.002',
      'versionCode': versionCode,
      'channel': 'development',
      'minSupportedVersionCode': 1,
      'apkUrl':
          'https://github.com/eShokTech/eShokAbarrotes/releases/download/dev-$versionCode/eshok-abarrotes.apk',
      'sha256': List.filled(64, 'a').join(),
      'sizeBytes': 1024,
      'releaseNotes': 'Prueba de actualización.',
      'publishedAt': '2026-12-07T06:00:00Z',
    };

    final client = MockClient((request) async {
      if (request.url.path.endsWith('/releases')) {
        return http.Response(jsonEncode(releases), 200);
      }
      if (request.url.path.endsWith('dev-52/eshok-abarrotes-update.json')) {
        return http.Response(jsonEncode(updateManifest(52)), 200);
      }
      if (request.url.path.endsWith('dev-107/eshok-abarrotes-update.json')) {
        return http.Response(jsonEncode(updateManifest(107)), 200);
      }
      return http.Response('Not found', 404);
    });
    final service = UpdateService(client);

    final update = await service.checkForUpdate(
      channel: 'development',
      installedVersionCode: 52,
    );

    expect(update, isNotNull);
    expect(update!.versionCode, 107);
    client.close();
  });

  test('ignora manifiestos historicos incompatibles y comprueba el release actual', () async {
    final releases = [
      {
        'tag_name': 'dev-49',
        'draft': false,
        'prerelease': true,
        'assets': [
          {
            'name': UpdateService.manifestAssetName,
            'browser_download_url':
                'https://github.com/eShokTech/eShokAbarrotes/releases/download/dev-49/eshok-abarrotes-update.json',
          },
        ],
      },
      {
        'tag_name': 'dev-117',
        'draft': false,
        'prerelease': true,
        'assets': [
          {
            'name': UpdateService.manifestAssetName,
            'browser_download_url':
                'https://github.com/eShokTech/eShokAbarrotes/releases/download/dev-117/eshok-abarrotes-update.json',
          },
        ],
      },
    ];

    final currentManifest = {
      'schemaVersion': 1,
      'applicationId': UpdateService.applicationId,
      'version': '0.1.0.001',
      'versionCode': 117,
      'channel': 'development',
      'minSupportedVersionCode': 1,
      'apkUrl':
          'https://github.com/eShokTech/eShokAbarrotes/releases/download/dev-117/eshok-abarrotes.apk',
      'sha256': List.filled(64, 'b').join(),
      'sizeBytes': 1024,
      'releaseNotes': 'Actualización de desarrollo.',
      'publishedAt': '2026-12-07T08:00:00Z',
    };

    final client = MockClient((request) async {
      if (request.url.path.endsWith('/releases')) {
        return http.Response(jsonEncode(releases), 200);
      }
      if (request.url.path.endsWith('dev-49/eshok-abarrotes-update.json')) {
        return http.Response(jsonEncode({
          'schemaVersion': 1,
          'applicationId': UpdateService.applicationId,
          'version': '0.1.1',
          'versionCode': 49,
          'channel': 'development',
        }), 200);
      }
      if (request.url.path.endsWith('dev-117/eshok-abarrotes-update.json')) {
        return http.Response(jsonEncode(currentManifest), 200);
      }
      return http.Response('Not found', 404);
    });
    final service = UpdateService(client);

    final update = await service.checkForUpdate(
      channel: 'development',
      installedVersionCode: 116,
    );

    expect(update, isNotNull);
    expect(update!.version, '0.1.0.001');
    expect(update.versionCode, 117);
    client.close();
  });

}
