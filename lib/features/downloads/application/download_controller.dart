import 'dart:async';
import 'dart:io';

import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/network/network_probe.dart';
import 'package:appcotasiptv/features/downloads/data/download_store.dart';
import 'package:appcotasiptv/features/downloads/data/native_download_bridge.dart';
import 'package:appcotasiptv/features/downloads/domain/download_models.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Descargas de películas para STREAM CODE y LOGIN COTAS.
/// El índice no guarda URL ni credenciales.
final class DownloadController extends ChangeNotifier {
  DownloadController({
    this._store,
    http.Client? client,
    NetworkProbe? network,
    this._documents,
    NativeDownloadBridge? native,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _network = network ?? const DnsNetworkProbe(),
       _native = native;

  final DownloadStore? _store;
  final http.Client _client;
  final bool _ownsClient;
  final NetworkProbe _network;
  final Future<Directory> Function()? _documents;
  final NativeDownloadBridge? _native;
  Timer? _poll;

  DownloadStore? _readyStore;
  List<DownloadRecord> records = const [];
  int usedBytes = 0;
  String? message;
  final Set<String> _cancelled = {};

  Future<DownloadStore> _ready() async {
    final existing = _readyStore;
    if (existing != null) {
      return existing;
    }
    if (_store != null) {
      _readyStore = _store;
      return _store;
    }
    final root = _documents == null
        ? await getApplicationDocumentsDirectory()
        : await _documents();
    final folder = Directory('${root.path}/cotas_downloads');
    await folder.create(recursive: true);
    _readyStore = FileDownloadStore(folder);
    return _readyStore!;
  }

  Future<void> restore() async {
    try {
      final store = await _ready();
      final loaded = await store.load();
      records = await _reconcile(store, loaded);
      usedBytes = await store.usedBytes();
      if (_native != null && records.any((item) => item.phase.isTransfer)) {
        await _native.kick();
        _ensurePoll();
      }
    } on Object catch (error) {
      debugPrint('cotas downloads restore failed: $error');
    }
    notifyListeners();
  }

  DownloadRecord? find({
    required String accountUserId,
    required String mode,
    required String contentId,
  }) {
    final key = '$accountUserId|$mode|$contentId';
    for (final record in records) {
      if (record.key == key) {
        return record;
      }
    }
    return null;
  }

  List<DownloadRecord> visible({
    required String accountUserId,
    String? mode,
  }) {
    return records
        .where((item) {
          if (item.accountUserId != accountUserId) {
            return false;
          }
          if (mode != null && mode.isNotEmpty && item.mode != mode) {
            return false;
          }
          return item.phase != DownloadPhase.cancelled;
        })
        .toList(growable: false);
  }

  String? localPath(DownloadRecord record) {
    if (record.phase != DownloadPhase.completed) {
      return null;
    }
    return _readyStore?.absolutePath(record.relativePath);
  }

  Future<bool> start({
    required String accountUserId,
    required String mode,
    required String contentId,
    required String title,
    required String extension,
    required Future<DownloadTarget?> Function() resolve,
    String? posterUrl,
    String? backdropUrl,
  }) async {
    message = null;
    if (!isDownloadableExtension(extension)) {
      message = UiText.downloadsNotAllowed;
      notifyListeners();
      return false;
    }
    if (!await _network.isOnline) {
      message = UiText.offlineOnlineBlocked;
      notifyListeners();
      return false;
    }
    final current = find(
      accountUserId: accountUserId,
      mode: mode,
      contentId: contentId,
    );
    if (current?.phase == DownloadPhase.running ||
        current?.phase == DownloadPhase.pending ||
        current?.phase == DownloadPhase.completed) {
      return current?.phase == DownloadPhase.completed;
    }
    DownloadTarget? target;
    try {
      target = await resolve();
    } on Object {
      message = UiText.downloadsFailed;
      notifyListeners();
      return false;
    }
    if (target == null || !isDownloadableExtension(target.extension)) {
      message = UiText.downloadsNotAllowed;
      notifyListeners();
      return false;
    }
    final store = await _ready();
    final relativePath = downloadRelativePath(
      accountUserId: accountUserId,
      mode: mode,
      contentId: contentId,
      extension: target.extension,
    );
    final record = DownloadRecord(
      accountUserId: accountUserId,
      mode: mode,
      contentId: contentId,
      title: title,
      relativePath: relativePath,
      bytes: 0,
      phase: DownloadPhase.running,
      posterUrl: posterUrl,
      backdropUrl: backdropUrl,
    );
    _cancelled.remove(record.key);
    final directory = store.storagePath;
    if (_native != null && directory != null) {
      _upsert(record.copyWith(phase: DownloadPhase.pending));
      await store.save(records);
      notifyListeners();
      final accepted = await _native.enqueue(
        key: record.key,
        url: target.uri.toString(),
        directory: directory,
        relativePath: relativePath,
        title: title,
        headers: target.headers,
      );
      if (!accepted) {
        await _fail(store, record, UiText.downloadsFailed);
        return false;
      }
      _ensurePoll();
      return true;
    }
    _upsert(record);
    await store.save(records);
    notifyListeners();
    try {
      final request = http.Request('GET', target.uri);
      request.followRedirects = true;
      request.maxRedirects = 3;
      request.headers.addAll(target.headers);
      final streamed = await _client.send(request);
      final status = streamed.statusCode;
      final total = streamed.contentLength;
      if (status < 200 || status >= 300) {
        await streamed.stream.drain<void>();
        await _fail(store, record, UiText.downloadsFailed);
        return false;
      }
      final contentType = streamed.headers['content-type']?.toLowerCase() ?? '';
      if (contentType.contains('mpegurl') || contentType.contains('mpeg-url')) {
        await streamed.stream.drain<void>();
        await _fail(store, record, UiText.downloadsNotAllowed);
        return false;
      }
      final free = await store.freeBytes();
      if (total != null && free != null && free < total + (8 * 1024 * 1024)) {
        await streamed.stream.drain<void>();
        await _fail(store, record, UiText.downloadsNoSpace);
        return false;
      }
      var lastNotified = 0;
      var receivedBytes = 0;
      await store.writeFile(
        relativePath: relativePath,
        bytes: streamed.stream,
        isCancelled: () => _cancelled.contains(record.key),
        onProgress: (received) {
          receivedBytes = received;
          if (received - lastNotified < 256 * 1024 && received != total) {
            return;
          }
          lastNotified = received;
          _upsert(
            record.copyWith(
              bytes: received,
              totalBytes: total,
              phase: DownloadPhase.running,
            ),
          );
          notifyListeners();
        },
      );
      if (_cancelled.contains(record.key)) {
        await store.deleteFile(relativePath);
        _remove(record.key);
        await store.save(records);
        usedBytes = await store.usedBytes();
        notifyListeners();
        return false;
      }
      _upsert(
        record.copyWith(
          bytes: total ?? receivedBytes,
          totalBytes: total,
          phase: DownloadPhase.completed,
        ),
      );
      await store.save(records);
      usedBytes = await store.usedBytes();
      message = null;
      notifyListeners();
      return true;
    } on DownloadPlaylistException {
      await _fail(store, record, UiText.downloadsNotAllowed);
      return false;
    } on Object {
      await _fail(store, record, UiText.downloadsFailed);
      return false;
    }
  }

  void cancel({
    required String accountUserId,
    required String mode,
    required String contentId,
  }) {
    final record = find(
      accountUserId: accountUserId,
      mode: mode,
      contentId: contentId,
    );
    if (record == null) {
      return;
    }
    _cancelled.add(record.key);
    final native = _native;
    if (native != null) {
      unawaited(native.cancel(record.key));
    }
  }

  Future<void> pause(DownloadRecord record) async {
    await _native?.pause(record.key);
    await _syncNative();
  }

  Future<void> resume(DownloadRecord record) async {
    await _native?.resume(record.key);
    _ensurePoll();
    await _syncNative();
  }

  Future<void> retry(DownloadRecord record) async {
    await _native?.retry(record.key);
    _ensurePoll();
    await _syncNative();
  }

  Future<void> delete(DownloadRecord record) async {
    _cancelled.add(record.key);
    final store = await _ready();
    await store.deleteFile(record.relativePath);
    _remove(record.key);
    await store.save(records);
    usedBytes = await store.usedBytes();
    notifyListeners();
  }

  Future<void> _fail(
    DownloadStore store,
    DownloadRecord record,
    String text,
  ) async {
    await store.deleteFile(record.relativePath);
    _remove(record.key);
    await store.save(records);
    usedBytes = await store.usedBytes();
    message = text;
    notifyListeners();
  }

  Future<Map<String, NativeDownloadStatus>> _jobs() async {
    final native = _native;
    if (native == null) {
      return const {};
    }
    try {
      final jobs = await native.snapshot();
      return {for (final job in jobs) job.key: job};
    } on Object catch (error) {
      debugPrint('cotas downloads snapshot failed: $error');
      return const {};
    }
  }

  Future<List<DownloadRecord>> _reconcile(
    DownloadStore store,
    List<DownloadRecord> loaded,
  ) async {
    final jobs = await _jobs();
    final kept = <DownloadRecord>[];
    for (final record in loaded) {
      final job = jobs[record.key];
      final active =
          record.phase.isTransfer || record.phase == DownloadPhase.paused;
      if (job == null) {
        if (active) {
          await store.deleteFile(record.relativePath);
          continue;
        }
        kept.add(record);
        continue;
      }
      if (job.phase == DownloadPhase.cancelled) {
        await store.deleteFile(record.relativePath);
        continue;
      }
      if (job.phase == DownloadPhase.completed) {
        if (await _fileIsComplete(store, record.relativePath, job.totalBytes)) {
          kept.add(
            record.copyWith(
              bytes: job.bytes,
              totalBytes: job.totalBytes,
              phase: DownloadPhase.completed,
            ),
          );
        } else {
          await store.deleteFile(record.relativePath);
        }
        continue;
      }
      kept.add(
        record.copyWith(
          bytes: job.bytes,
          totalBytes: job.totalBytes,
          clearTotal: job.totalBytes == null,
          phase: job.phase,
        ),
      );
    }
    await store.save(kept);
    return kept;
  }

  Future<bool> _fileIsComplete(
    DownloadStore store,
    String relativePath,
    int? total,
  ) async {
    final path = store.absolutePath(relativePath);
    if (path == null) {
      return false;
    }
    final file = File(path);
    if (!await file.exists()) {
      return false;
    }
    final length = await file.length();
    if (length <= 0) {
      return false;
    }
    if (total != null && total > 0 && length != total) {
      return false;
    }
    final head = <int>[];
    await for (final chunk in file.openRead(0, length < 32 ? length : 32)) {
      head.addAll(chunk);
      if (head.length >= 32) {
        break;
      }
    }
    return !looksLikePlaylist(head);
  }

  void _ensurePoll() {
    if (_native == null || _poll != null) {
      return;
    }
    _poll = Timer.periodic(const Duration(seconds: 1), (_) {
      unawaited(_syncNative());
    });
  }

  Future<void> _syncNative() async {
    if (_native == null) {
      return;
    }
    try {
      final store = await _ready();
      final next = await _reconcile(store, records);
      final changed = next.length != records.length ||
          next.any((item) {
            final previous = find(
              accountUserId: item.accountUserId,
              mode: item.mode,
              contentId: item.contentId,
            );
            return previous == null ||
                previous.phase != item.phase ||
                previous.bytes != item.bytes ||
                previous.totalBytes != item.totalBytes;
          });
      records = next;
      if (changed) {
        usedBytes = await store.usedBytes();
        notifyListeners();
      }
      if (!records.any((item) => item.phase.isTransfer)) {
        _poll?.cancel();
        _poll = null;
      }
    } on Object catch (error) {
      debugPrint('cotas downloads sync failed: $error');
    }
  }

  void _upsert(DownloadRecord record) {
    final next = [...records.where((item) => item.key != record.key), record];
    records = next;
  }

  void _remove(String key) {
    records = records.where((item) => item.key != key).toList(growable: false);
  }

  @override
  void dispose() {
    _poll?.cancel();
    if (_ownsClient) {
      _client.close();
    }
    super.dispose();
  }
}

String formatByteSize(int bytes) {
  if (bytes < 1024) {
    return '$bytes B';
  }
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
}
