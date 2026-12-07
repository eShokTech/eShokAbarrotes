import 'dart:convert';
import 'dart:io';

import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../domain/app_update_manifest.dart';

class UpdateException implements Exception {
  const UpdateException(this.message);

  final String message;

  @override
  String toString() => message;
}

class UpdateService {
  UpdateService(this._client, {this._temporaryDirectory});

  static const repositoryOwner = 'eShokTech';
  static const repositoryName = 'eShokAbarrotes';
  static const applicationId = 'com.eshoktech.eshok_abarrotes';
  static const manifestAssetName = 'eshok-abarrotes-update.json';

  final http.Client _client;
  final Directory? _temporaryDirectory;

  Future<AppUpdateManifest?> checkForUpdate({
    required String channel,
    required int installedVersionCode,
  }) async {
    if (!AppUpdateManifest.supportedChannels.contains(channel)) {
      throw const UpdateException('El canal de actualizaciones no es válido.');
    }

    final releasesUri = Uri.https(
      'api.github.com',
      '/repos/$repositoryOwner/$repositoryName/releases',
      {'per_page': '30'},
    );
    final releasesResponse = await _client.get(
      releasesUri,
      headers: const {
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      },
    );

    if (releasesResponse.statusCode != 200) {
      throw const UpdateException(
        'No pudimos consultar GitHub. Inténtalo de nuevo más tarde.',
      );
    }

    final decoded = jsonDecode(releasesResponse.body);
    if (decoded is! List) {
      throw const UpdateException('GitHub devolvió una respuesta inesperada.');
    }

    AppUpdateManifest? newestUpdate;

    for (final item in decoded) {
      if (item is! Map<String, dynamic> || item['draft'] == true) {
        continue;
      }
      final tag = item['tag_name'];
      final isPrerelease = item['prerelease'] == true;
      final matchesChannel = switch (channel) {
        'stable' => !isPrerelease,
        'beta' => isPrerelease && tag is String && tag.contains('-beta'),
        'development' =>
          isPrerelease && tag is String && tag.startsWith('dev-'),
        _ => false,
      };
      if (!matchesChannel) {
        continue;
      }

      final assets = item['assets'];
      if (assets is! List) {
        continue;
      }
      Map<String, dynamic>? manifestAsset;
      for (final asset in assets.whereType<Map<String, dynamic>>()) {
        if (asset['name'] == manifestAssetName) {
          manifestAsset = asset;
          break;
        }
      }
      final manifestUrl = manifestAsset?['browser_download_url'];
      if (manifestUrl is! String) {
        continue;
      }

      final manifestUri = Uri.tryParse(manifestUrl);
      if (manifestUri == null ||
          manifestUri.scheme != 'https' ||
          manifestUri.host.toLowerCase() != 'github.com') {
        continue;
      }

      // Una instalación nueva puede encontrar releases históricos del mismo
      // canal con manifiestos de esquemas/versiones anteriores. Un manifiesto
      // antiguo inválido no debe bloquear la comprobación de releases actuales.
      try {
        final manifestResponse = await _client.get(manifestUri);
        if (manifestResponse.statusCode != 200) {
          continue;
        }

        final manifestJson = jsonDecode(manifestResponse.body);
        if (manifestJson is! Map<String, dynamic>) {
          continue;
        }

        final manifest = AppUpdateManifest.fromJson(
          manifestJson,
          expectedApplicationId: applicationId,
          expectedChannel: channel,
        );
        if (manifest.isNewerThan(installedVersionCode) &&
            (newestUpdate == null ||
                manifest.versionCode > newestUpdate.versionCode)) {
          newestUpdate = manifest;
        }
      } on FormatException {
        // Ignora manifiestos antiguos/incompatibles y continúa con los demás.
        continue;
      } on TypeError {
        // Un JSON histórico con tipos incorrectos tampoco debe detener el canal.
        continue;
      } on http.ClientException {
        // Un asset histórico inaccesible se omite; otros releases pueden servir.
        continue;
      }
    }

    // GitHub Releases no garantiza que el primer release coincidente sea
    // el de mayor versionCode. Examina todos los releases del canal antes
    // de decidir que la instalación está actualizada.
    return newestUpdate;
  }

  Future<File> downloadAndVerify(
    AppUpdateManifest manifest, {
    void Function(int receivedBytes, int totalBytes)? onProgress,
  }) async {
    final directory = _temporaryDirectory ?? await getTemporaryDirectory();
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final destination = File(
      '${directory.path}/eshok-abarrotes-${manifest.versionCode}.apk',
    );
    final partial = File('${destination.path}.part');
    if (await partial.exists()) {
      await partial.delete();
    }

    IOSink? fileSink;
    final digestOutput = AccumulatorSink<Digest>();
    final hashInput = sha256.startChunkedConversion(digestOutput);
    var receivedBytes = 0;

    try {
      final response = await _client.send(http.Request('GET', manifest.apkUrl));
      if (response.statusCode != 200) {
        throw const UpdateException('GitHub no pudo entregar el archivo APK.');
      }
      if (response.contentLength != null &&
          response.contentLength != manifest.sizeBytes) {
        throw const UpdateException('El tamaño del archivo no coincide con el manifiesto.');
      }

      fileSink = partial.openWrite();
      await for (final chunk in response.stream) {
        receivedBytes += chunk.length;
        if (receivedBytes > manifest.sizeBytes ||
            receivedBytes > AppUpdateManifest.maxApkSizeBytes) {
          throw const UpdateException('La descarga superó el tamaño autorizado.');
        }
        fileSink.add(chunk);
        hashInput.add(chunk);
        onProgress?.call(receivedBytes, manifest.sizeBytes);
      }
      await fileSink.flush();
      await fileSink.close();
      fileSink = null;
      hashInput.close();

      if (receivedBytes != manifest.sizeBytes) {
        throw const UpdateException('La descarga quedó incompleta.');
      }
      if (digestOutput.events.single.toString().toLowerCase() != manifest.sha256) {
        throw const UpdateException('La verificación de integridad falló. El APK fue rechazado.');
      }

      if (await destination.exists()) {
        await destination.delete();
      }
      return await partial.rename(destination.path);
    } catch (error) {
      await fileSink?.close();
      if (await partial.exists()) {
        await partial.delete();
      }
      if (error is UpdateException) {
        rethrow;
      }
      throw const UpdateException(
        'No pudimos descargar la actualización. Revisa tu conexión e inténtalo otra vez.',
      );
    }
  }
}
