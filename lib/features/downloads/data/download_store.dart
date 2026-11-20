import 'dart:convert';
import 'dart:io';

import 'package:appcotasiptv/features/downloads/domain/download_models.dart';

abstract class DownloadStore {
  Future<List<DownloadRecord>> load();

  Future<void> save(List<DownloadRecord> records);

  Future<void> writeFile({
    required String relativePath,
    required Stream<List<int>> bytes,
    required void Function(int received) onProgress,
    required bool Function() isCancelled,
  });

  Future<void> deleteFile(String relativePath);

  Future<int> usedBytes();

  Future<int?> freeBytes();

  String? absolutePath(String relativePath);

  /// Carpeta privada donde viven los archivos. Nula en el almacén de pruebas.
  String? get storagePath;
}

final class MemoryDownloadStore implements DownloadStore {
  final files = <String, List<int>>{};
  List<DownloadRecord> records = [];
  int? free = 1 << 30;

  @override
  Future<List<DownloadRecord>> load() async => List.of(records);

  @override
  Future<void> save(List<DownloadRecord> records) async {
    this.records = List.of(records);
  }

  @override
  Future<void> writeFile({
    required String relativePath,
    required Stream<List<int>> bytes,
    required void Function(int received) onProgress,
    required bool Function() isCancelled,
  }) async {
    final collected = <int>[];
    await for (final chunk in bytes) {
      if (isCancelled()) {
        files.remove(relativePath);
        return;
      }
      collected.addAll(chunk);
      onProgress(collected.length);
    }
    if (looksLikePlaylist(collected)) {
      throw const DownloadPlaylistException();
    }
    files[relativePath] = collected;
  }

  @override
  Future<void> deleteFile(String relativePath) async {
    files.remove(relativePath);
  }

  @override
  Future<int> usedBytes() async {
    var total = 0;
    for (final file in files.values) {
      total += file.length;
    }
    return total;
  }

  @override
  Future<int?> freeBytes() async => free;

  @override
  String? absolutePath(String relativePath) => null;

  @override
  String? get storagePath => null;
}

final class FileDownloadStore implements DownloadStore {
  FileDownloadStore(this.root);

  final Directory root;

  File get _index => File('${root.path}/index.json');

  @override
  Future<List<DownloadRecord>> load() async {
    if (!await _index.exists()) {
      return const [];
    }
    try {
      final decoded = jsonDecode(await _index.readAsString());
      if (decoded is! List) {
        return const [];
      }
      return decoded.map(DownloadRecord.fromJson).whereType<DownloadRecord>().toList();
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> save(List<DownloadRecord> records) async {
    await root.create(recursive: true);
    final payload = jsonEncode(records.map((item) => item.toJson()).toList());
    await _index.writeAsString(payload);
  }

  @override
  Future<void> writeFile({
    required String relativePath,
    required Stream<List<int>> bytes,
    required void Function(int received) onProgress,
    required bool Function() isCancelled,
  }) async {
    final file = _file(relativePath);
    await file.parent.create(recursive: true);
    final sink = file.openWrite();
    var received = 0;
    var playlist = false;
    try {
      await for (final chunk in bytes) {
        if (isCancelled()) {
          await sink.close();
          if (await file.exists()) {
            await file.delete();
          }
          return;
        }
        if (received == 0 && looksLikePlaylist(chunk)) {
          playlist = true;
          break;
        }
        sink.add(chunk);
        received += chunk.length;
        onProgress(received);
      }
    } finally {
      await sink.close();
    }
    if (playlist) {
      if (await file.exists()) {
        await file.delete();
      }
      throw const DownloadPlaylistException();
    }
  }

  @override
  Future<void> deleteFile(String relativePath) async {
    final file = _file(relativePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<int> usedBytes() async {
    if (!await root.exists()) {
      return 0;
    }
    var total = 0;
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is File && !entity.path.endsWith('index.json')) {
        total += await entity.length();
      }
    }
    return total;
  }

  @override
  Future<int?> freeBytes() async {
    try {
      final result = await Process.run('df', ['-k', root.path]);
      if (result.exitCode != 0) {
        return null;
      }
      final lines = '${result.stdout}'.trim().split('\n');
      if (lines.isEmpty) {
        return null;
      }
      final parts = lines.last.trim().split(RegExp(r'\s+'));
      final useIndex = parts.indexWhere((part) => part.endsWith('%'));
      if (useIndex < 1) {
        return null;
      }
      final kilobytes = int.tryParse(parts[useIndex - 1]);
      if (kilobytes == null) {
        return null;
      }
      return kilobytes * 1024;
    } on Object {
      return null;
    }
  }

  @override
  String? absolutePath(String relativePath) => _file(relativePath).path;

  @override
  String? get storagePath => root.path;

  File _file(String relativePath) {
    final segments = relativePath.split('/');
    if (segments.length != 3 || segments.any((part) => part.contains('..'))) {
      throw const FormatException('Ruta de descarga inválida.');
    }
    return File('${root.path}/$relativePath');
  }
}

final class DownloadPlaylistException implements Exception {
  const DownloadPlaylistException();
}
