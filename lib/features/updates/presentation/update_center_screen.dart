import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../bootstrap/providers/business_settings_provider.dart';
import '../data/update_service.dart';
import '../domain/app_update_manifest.dart';
import '../providers/update_service_provider.dart';

class UpdateCenterScreen extends ConsumerStatefulWidget {
  const UpdateCenterScreen({super.key});

  @override
  ConsumerState<UpdateCenterScreen> createState() =>
      _UpdateCenterScreenState();
}

class _UpdateCenterScreenState extends ConsumerState<UpdateCenterScreen> {
  late final Future<PackageInfo> _packageInfoFuture =
      PackageInfo.fromPlatform();

  bool _checking = false;
  bool _downloading = false;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  AppUpdateManifest? _availableUpdate;
  File? _downloadedApk;
  String? _message;
  bool _isError = false;


  Future<void> _checkForUpdate() async {
    if (_checking || _downloading) {
      return;
    }
    setState(() {
      _checking = true;
      _message = null;
      _isError = false;
      _availableUpdate = null;
      _downloadedApk = null;
    });
    try {
      final packageInfo = await _packageInfoFuture;
      final settings = await ref.read(currentBusinessSettingsProvider.future);
      if (settings == null) {
        throw const UpdateException('Primero debes configurar tu tienda.');
      }
      final manifest = await ref.read(updateServiceProvider).checkForUpdate(
        channel: settings.updateChannel,
        installedVersionCode: int.tryParse(packageInfo.buildNumber) ?? 0,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _availableUpdate = manifest;
        _message = manifest == null
            ? 'Tu aplicación está actualizada en el canal seleccionado.'
            : 'Hay una nueva versión disponible.';
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _isError = true;
          _message = error is UpdateException
              ? error.message
              : 'No pudimos comprobar las actualizaciones.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _checking = false);
      }
    }
  }

  Future<void> _downloadUpdate() async {
    final manifest = _availableUpdate;
    if (manifest == null || _downloading) {
      return;
    }
    setState(() {
      _downloading = true;
      _receivedBytes = 0;
      _totalBytes = manifest.sizeBytes;
      _message = 'Descargando actualización...';
      _isError = false;
    });
    try {
      final file = await ref.read(updateServiceProvider).downloadAndVerify(
        manifest,
        onProgress: (received, total) {
          if (mounted) {
            setState(() {
              _receivedBytes = received;
              _totalBytes = total;
            });
          }
        },
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _downloadedApk = file;
        _message = 'Descarga completa. Integridad verificada.';
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _isError = true;
          _message = error is UpdateException
              ? error.message
              : 'No pudimos descargar la actualización.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _downloading = false);
      }
    }
  }

  Future<void> _installUpdate() async {
    final file = _downloadedApk;
    if (file == null || !Platform.isAndroid) {
      return;
    }
    try {
      final result = await OpenFilex.open(
        file.path,
        type: 'application/vnd.android.package-archive',
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _message = result.message.isEmpty
            ? 'Android recibió la solicitud. Sigue las indicaciones del instalador.'
            : result.message;
        _isError = result.type != ResultType.done;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isError = true;
          _message = 'No pudimos abrir el instalador de Android.';
        });
      }
    }
  }

  String _channelLabel(String channel) => switch (channel) {
        'stable' => 'Estable',
        'beta' => 'Beta',
        'development' => 'Desarrollo',
        _ => 'Desconocido',
      };

  String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }

  @override
  Widget build(BuildContext context) {
    final selectedChannel =
        ref.watch(currentBusinessSettingsProvider).valueOrNull?.updateChannel;
    final channelText = selectedChannel == null
        ? 'No configurado'
        : _channelLabel(selectedChannel);
    return Scaffold(
      appBar: AppBar(title: const Text('Actualizaciones')),
      body: SafeArea(
        child: FutureBuilder<PackageInfo>(
          future: _packageInfoFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return const Center(
                child: Text('No pudimos leer la versión instalada.'),
              );
            }
            final info = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.system_update_alt, size: 28),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Centro de actualizaciones',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text('Versión instalada: ${info.version}'),
                        Text('Código de compilación: ${info.buildNumber}'),
                        Text('Canal de actualizaciones: $channelText'),
                        const SizedBox(height: 8),
                        const Text(
                          'Las actualizaciones se consultan desde GitHub. Tus datos locales se conservan al instalar una versión firmada con la misma identidad de aplicación.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (!Platform.isAndroid)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'La instalación desde GitHub está habilitada para Android. En iOS las actualizaciones se distribuirán mediante TestFlight o App Store.',
                      ),
                    ),
                  )
                else ...[
                  FilledButton.icon(
                    onPressed: _checking || _downloading
                        ? null
                        : _checkForUpdate,
                    icon: _checking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh),
                    label: Text(
                      _checking ? 'Buscando...' : 'Buscar actualizaciones',
                    ),
                  ),
                  if (_availableUpdate != null) ...[
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Versión ${_availableUpdate!.version}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text('Canal: ${_channelLabel(_availableUpdate!.channel)}'),
                            Text('Tamaño: ${_formatBytes(_availableUpdate!.sizeBytes)}'),
                            const SizedBox(height: 12),
                            const Text(
                              'Novedades',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(_availableUpdate!.releaseNotes),
                            const SizedBox(height: 14),
                            if (_downloading)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  LinearProgressIndicator(
                                    value: _totalBytes == 0
                                        ? null
                                        : _receivedBytes / _totalBytes,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${_formatBytes(_receivedBytes)} de ${_formatBytes(_totalBytes)}',
                                  ),
                                ],
                              ),
                            if (_downloadedApk == null)
                              FilledButton.icon(
                                onPressed: _downloading ? null : _downloadUpdate,
                                icon: const Icon(Icons.download),
                                label: const Text('Descargar actualización'),
                              )
                            else
                              FilledButton.icon(
                                onPressed: _installUpdate,
                                icon: const Icon(Icons.install_mobile),
                                label: const Text('Instalar actualización'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
                if (_message != null) ...[
                  const SizedBox(height: 14),
                  Card(
                    color: _isError
                        ? Theme.of(context).colorScheme.errorContainer
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(_message!),
                    ),
                  ),
                ],
                if (Platform.isAndroid) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Android puede pedirte que autorices a eShokAbarrotes para instalar aplicaciones. La instalación siempre se confirma desde el instalador del sistema.',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
