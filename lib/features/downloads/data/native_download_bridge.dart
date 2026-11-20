import 'dart:io';

import 'package:appcotasiptv/features/downloads/domain/download_models.dart';
import 'package:flutter/services.dart';

/// Estado que Android reporta sin URL ni cabeceras.
final class NativeDownloadStatus {
  const NativeDownloadStatus({
    required this.key,
    required this.phase,
    required this.bytes,
    this.totalBytes,
    this.relativePath,
  });

  final String key;
  final DownloadPhase phase;
  final int bytes;
  final int? totalBytes;
  final String? relativePath;

  static NativeDownloadStatus? fromMap(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final key = raw['key'];
    final phaseName = raw['phase'];
    final bytes = raw['bytes'];
    if (key is! String || phaseName is! String || bytes is! int) {
      return null;
    }
    final phase = DownloadPhase.values.where((item) => item.name == phaseName);
    if (phase.isEmpty) {
      return null;
    }
    final total = raw['totalBytes'];
    final path = raw['relativePath'];
    return NativeDownloadStatus(
      key: key,
      phase: phase.first,
      bytes: bytes,
      totalBytes: total is int ? total : null,
      relativePath: path is String ? path : null,
    );
  }
}

/// Descarga persistente en Android. Las pruebas no usan este canal.
final class NativeDownloadBridge {
  NativeDownloadBridge({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName);

  static const _channelName = 'com.cotasperu.iptv/downloads';

  final MethodChannel _channel;

  static bool get supported => Platform.isAndroid;

  Future<bool> enqueue({
    required String key,
    required String url,
    required String directory,
    required String relativePath,
    required String title,
    Map<String, String> headers = const {},
  }) async {
    final ok = await _channel.invokeMethod<bool>('enqueue', {
      'key': key,
      'url': url,
      'directory': directory,
      'relativePath': relativePath,
      'title': title,
      'headers': headers,
    });
    return ok == true;
  }

  Future<void> pause(String key) => _command('pause', key);

  Future<void> resume(String key) => _command('resume', key);

  Future<void> cancel(String key) => _command('cancel', key);

  Future<void> retry(String key) => _command('retry', key);

  Future<void> kick() => _channel.invokeMethod<void>('kick');

  Future<void> _command(String method, String key) {
    return _channel.invokeMethod<void>(method, {'key': key});
  }

  Future<List<NativeDownloadStatus>> snapshot() async {
    final raw = await _channel.invokeMethod<List<Object?>>('snapshot');
    if (raw == null) {
      return const [];
    }
    return raw.map(NativeDownloadStatus.fromMap).whereType<NativeDownloadStatus>().toList();
  }
}
