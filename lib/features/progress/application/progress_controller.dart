import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:appcotasiptv/features/progress/data/progress_api.dart';
import 'package:appcotasiptv/features/progress/data/progress_store.dart';
import 'package:appcotasiptv/features/progress/domain/playback_progress.dart';
import 'package:flutter/foundation.dart';

final class ProgressController extends ChangeNotifier {
  ProgressController({required ProgressStore store, required ProgressApi api})
    : _store = store,
      _api = api;

  final ProgressStore _store;
  final ProgressApi _api;

  Map<String, PlaybackProgressEntry> _entries = {};
  bool ready = false;

  Future<void> load() async {
    _entries = await _store.readAll();
    ready = true;
    notifyListeners();
    try {
      final remote = await _api.list();
      for (final entry in remote) {
        _entries[entry.contentKey] = entry;
      }
      await _store.writeAll(_entries);
      notifyListeners();
    } on AppFailure {
      // Local-only hasta que exista el endpoint.
    } on Object {
      // Ignorar.
    }
  }

  PlaybackProgressEntry? of(String contentKey) => _entries[contentKey];

  WatchStatus statusFor(String contentKey) =>
      _entries[contentKey]?.watchStatus ?? WatchStatus.notStarted;

  WatchStatus episodeStatus({
    required String seriesId,
    required int seasonNumber,
    required String episodeId,
  }) {
    return statusFor(
      PlaybackProgressEntry.keyForEpisode(
        seriesId: seriesId,
        seasonNumber: seasonNumber,
        episodeId: episodeId,
      ),
    );
  }

  Future<void> save(PlaybackProgressEntry entry) async {
    _entries[entry.contentKey] = entry;
    notifyListeners();
    await _store.writeAll(_entries);
    try {
      final saved = await _api.upsert(entry);
      _entries[saved.contentKey] = saved;
      await _store.writeAll(_entries);
    } on AppFailure {
      // Queda en local.
    } on Object {
      // Ignorar.
    }
  }

  Future<void> savePosition({
    required String contentKey,
    required String contentType,
    required String contentId,
    required int positionMs,
    required int durationMs,
    String? seriesId,
    int? seasonNumber,
    String? episodeId,
  }) {
    final completed = durationMs > 0 && positionMs / durationMs >= 0.9;
    return save(
      PlaybackProgressEntry(
        contentKey: contentKey,
        contentType: contentType,
        contentId: contentId,
        positionMs: positionMs,
        durationMs: durationMs,
        updatedAt: DateTime.now().toUtc(),
        seriesId: seriesId,
        seasonNumber: seasonNumber,
        episodeId: episodeId,
        completed: completed,
      ),
    );
  }

  void clear() {
    _entries = {};
    notifyListeners();
  }
}
