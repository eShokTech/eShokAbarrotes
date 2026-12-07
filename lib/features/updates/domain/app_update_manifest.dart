class AppUpdateManifest {
  const AppUpdateManifest({
    required this.applicationId, required this.version, required this.versionCode,
    required this.channel, required this.minSupportedVersionCode, required this.apkUrl,
    required this.sha256, required this.sizeBytes, required this.releaseNotes,
    required this.publishedAt,
  });
  static const maxApkSizeBytes = 250 * 1024 * 1024;
  static const supportedChannels = {'stable', 'beta', 'development'};
  final String applicationId, version, channel, sha256, releaseNotes;
  final int versionCode, minSupportedVersionCode, sizeBytes;
  final Uri apkUrl;
  final DateTime publishedAt;

  factory AppUpdateManifest.fromJson(Map<String, dynamic> json, {
    required String expectedApplicationId, required String expectedChannel,
  }) {
    String requiredString(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) { throw FormatException('El campo "$key" no es válido.'); }
      return value.trim();
    }
    int requiredInt(String key) {
      final value = json[key];
      if (value is! int || value < 0) { throw FormatException('El campo "$key" no es válido.'); }
      return value;
    }
    if (requiredInt('schemaVersion') != 1) { throw const FormatException('La versión del manifiesto no es compatible.'); }
    final applicationId = requiredString('applicationId');
    if (applicationId != expectedApplicationId) { throw const FormatException('La actualización pertenece a otra aplicación.'); }
    final channel = requiredString('channel');
    if (!supportedChannels.contains(channel) || channel != expectedChannel) { throw const FormatException('La actualización no pertenece al canal seleccionado.'); }
    final version = requiredString('version');
    if (!RegExp(r'^\d+\.\d+\.\d+\.\d{3}$').hasMatch(version)) {
      throw const FormatException('La versión publicada no tiene el formato X.Y.Z.NNN.');
    }
    final versionCode = requiredInt('versionCode');
    final minSupportedVersionCode = requiredInt('minSupportedVersionCode');
    if (versionCode == 0 || minSupportedVersionCode > versionCode) throw const FormatException('Los códigos de versión del manifiesto son inconsistentes.');
    final apkUrl = Uri.tryParse(requiredString('apkUrl'));
    if (apkUrl == null || apkUrl.scheme != 'https' || apkUrl.host.toLowerCase() != 'github.com' || !apkUrl.path.contains('/releases/download/')) {
      throw const FormatException('La dirección del APK no es un enlace de GitHub Releases válido.');
    }
    final hash = requiredString('sha256').toLowerCase();
    if (!RegExp(r'^[a-f0-9]{64}
    final sizeBytes = requiredInt('sizeBytes');
    if (sizeBytes == 0 || sizeBytes > maxApkSizeBytes) { throw const FormatException('El tamaño del APK está fuera del límite permitido.'); }
    final publishedAt = DateTime.tryParse(requiredString('publishedAt'));
    if (publishedAt == null) { throw const FormatException('La fecha de publicación no es válida.'); }
    return AppUpdateManifest(
      applicationId: applicationId, version: version, versionCode: versionCode, channel: channel,
      minSupportedVersionCode: minSupportedVersionCode, apkUrl: apkUrl, sha256: hash,
      sizeBytes: sizeBytes, releaseNotes: requiredString('releaseNotes'), publishedAt: publishedAt.toUtc(),
    );
  }
  bool isNewerThan(int installedVersionCode) => versionCode > installedVersionCode;
}
).hasMatch(hash)) { throw const FormatException('La huella SHA-256 no es válida.'); }
    final sizeBytes = requiredInt('sizeBytes');
    if (sizeBytes == 0 || sizeBytes > maxApkSizeBytes) throw const FormatException('El tamaño del APK está fuera del límite permitido.');
    final publishedAt = DateTime.tryParse(requiredString('publishedAt'));
    if (publishedAt == null) throw const FormatException('La fecha de publicación no es válida.');
    return AppUpdateManifest(
      applicationId: applicationId, version: version, versionCode: versionCode, channel: channel,
      minSupportedVersionCode: minSupportedVersionCode, apkUrl: apkUrl, sha256: hash,
      sizeBytes: sizeBytes, releaseNotes: requiredString('releaseNotes'), publishedAt: publishedAt.toUtc(),
    );
  }
  bool isNewerThan(int installedVersionCode) => versionCode > installedVersionCode;
}
