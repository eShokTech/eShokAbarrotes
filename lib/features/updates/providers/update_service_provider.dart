import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import '../../bootstrap/providers/business_settings_provider.dart';
import '../domain/app_update_manifest.dart';

import '../data/update_service.dart';

final updateServiceProvider = Provider<UpdateService>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return UpdateService(client);
});

/// Comprueba automáticamente si existe una versión más reciente para el canal
/// configurado en la tienda. Riverpod conserva el resultado durante la sesión.
final availableAppUpdateProvider = FutureProvider<AppUpdateManifest?>((ref) async {
  final updateService = ref.watch(updateServiceProvider);
  final settings = await ref.watch(currentBusinessSettingsProvider.future);
  if (settings == null) {
    return null;
  }

  final packageInfo = await PackageInfo.fromPlatform();
  final installedVersionCode = int.tryParse(packageInfo.buildNumber) ?? 0;

  return updateService.checkForUpdate(
    channel: settings.updateChannel,
    installedVersionCode: installedVersionCode,
  );
});
