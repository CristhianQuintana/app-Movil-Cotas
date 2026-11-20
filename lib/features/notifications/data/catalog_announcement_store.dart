import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

final class CatalogAnnouncementStore {
  CatalogAnnouncementStore({
    SharedPreferences? preferences,
    DateTime Function()? now,
  }) : _preferences = preferences,
       _now = now ?? DateTime.now;

  static const _prefix = 'catalogAnnouncements.v1';
  static const maxProcessedIds = 2000;
  static const minimumSyncInterval = Duration(seconds: 45);
  static const _maximumBackoff = Duration(hours: 6);

  SharedPreferences? _preferences;
  final DateTime Function() _now;

  Future<SharedPreferences> _ensurePreferences() async =>
      _preferences ??= await SharedPreferences.getInstance();

  String _userKey(String userId, String suffix) {
    final normalized = base64Url
        .encode(utf8.encode(userId))
        .replaceAll('=', '');
    return '$_prefix.$normalized.$suffix';
  }

  Future<String?> readSyncCursor(String userId) async {
    final prefs = await _ensurePreferences();
    return prefs.getString(_userKey(userId, 'syncCursor'));
  }

  Future<Set<String>> readProcessedIds(String userId) async {
    final prefs = await _ensurePreferences();
    return (prefs.getStringList(_userKey(userId, 'processedIds')) ?? const [])
        .toSet();
  }

  Future<bool> canSync(String userId, {DateTime? now}) async {
    final prefs = await _ensurePreferences();
    final clock = now ?? _now();
    final key = _userKey(userId, 'lastAttemptAt');
    final lastAttempt = prefs.getInt(key);
    if (lastAttempt == null) {
      return true;
    }
    final failures = prefs.getInt(_userKey(userId, 'failureCount')) ?? 0;
    final multiplier = failures <= 1
        ? 1
        : 1 << (failures - 1).clamp(0, 5).toInt();
    final spacing = Duration(
      milliseconds: (minimumSyncInterval.inMilliseconds * multiplier)
          .clamp(
            minimumSyncInterval.inMilliseconds,
            _maximumBackoff.inMilliseconds,
          )
          .toInt(),
    );
    final elapsed = clock.millisecondsSinceEpoch - lastAttempt;
    final retryUntil = prefs.getInt(_userKey(userId, 'retryAfterUntil')) ?? 0;
    return elapsed >= spacing.inMilliseconds &&
        clock.millisecondsSinceEpoch >= retryUntil;
  }

  Future<void> recordAttempt(String userId, {DateTime? at}) async {
    final prefs = await _ensurePreferences();
    final ok = await prefs.setInt(
      _userKey(userId, 'lastAttemptAt'),
      (at ?? _now()).millisecondsSinceEpoch,
    );
    if (!ok) {
      throw StateError('No se pudo persistir el intento de sincronización.');
    }
  }

  Future<void> recordFailure(String userId, {Duration? retryAfter}) async {
    final prefs = await _ensurePreferences();
    final key = _userKey(userId, 'failureCount');
    final failuresSaved = await prefs.setInt(key, (prefs.getInt(key) ?? 0) + 1);
    if (!failuresSaved) {
      throw StateError('No se pudo persistir el backoff de sincronización.');
    }
    if (retryAfter != null) {
      final retrySaved = await prefs.setInt(
        _userKey(userId, 'retryAfterUntil'),
        _now().add(retryAfter).millisecondsSinceEpoch,
      );
      if (!retrySaved) {
        throw StateError('No se pudo persistir Retry-After.');
      }
    }
  }

  Future<void> recordSuccess(String userId) async {
    final prefs = await _ensurePreferences();
    final ok = await prefs.setInt(_userKey(userId, 'failureCount'), 0);
    if (!ok) {
      throw StateError('No se pudo restablecer el backoff de sincronización.');
    }
    final retryRemoved = await prefs.remove(
      _userKey(userId, 'retryAfterUntil'),
    );
    if (!retryRemoved) {
      throw StateError('No se pudo limpiar Retry-After.');
    }
  }

  Future<void> markProcessed(String userId, Iterable<String> ids) async {
    final prefs = await _ensurePreferences();
    final key = _userKey(userId, 'processedIds');
    final current = prefs.getStringList(key) ?? const <String>[];
    final combined = <String>{...current, ...ids.where((id) => id.isNotEmpty)};
    final next = combined.toList(growable: false);
    final retained = next.length <= maxProcessedIds
        ? next
        : next.sublist(next.length - maxProcessedIds);
    final ok = await prefs.setStringList(key, retained);
    if (!ok) {
      throw StateError('No se pudieron persistir los anuncios procesados.');
    }
  }

  Future<void> commitSyncCursor(String userId, String cursor) async {
    if (cursor.isEmpty) {
      throw const FormatException('El cursor de sincronización está vacío.');
    }
    final prefs = await _ensurePreferences();
    final ok = await prefs.setString(_userKey(userId, 'syncCursor'), cursor);
    if (!ok) {
      throw StateError('No se pudo persistir el cursor de anuncios.');
    }
  }
}
