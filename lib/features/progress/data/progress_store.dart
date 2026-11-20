import 'dart:convert';

import 'package:appcotasiptv/features/progress/domain/playback_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class ProgressStore {
  Future<Map<String, PlaybackProgressEntry>> readAll();
  Future<void> writeAll(Map<String, PlaybackProgressEntry> entries);
}

final class SharedProgressStore implements ProgressStore {
  SharedProgressStore({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;
  static const _key = 'cotas.playback_progress.v1';

  Future<SharedPreferences> _ensure() async =>
      _prefs ??= await SharedPreferences.getInstance();

  @override
  Future<Map<String, PlaybackProgressEntry>> readAll() async {
    final prefs = await _ensure();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      return {};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return {};
      }
      final result = <String, PlaybackProgressEntry>{};
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is Map) {
          final parsed = PlaybackProgressEntry.fromJson(
            value.map((k, v) => MapEntry('$k', v)),
          );
          if (parsed.contentKey.isNotEmpty) {
            result[parsed.contentKey] = parsed;
          }
        }
      }
      return result;
    } on Object {
      return {};
    }
  }

  @override
  Future<void> writeAll(Map<String, PlaybackProgressEntry> entries) async {
    final prefs = await _ensure();
    final payload = {
      for (final entry in entries.entries) entry.key: entry.value.toJson(),
    };
    await prefs.setString(_key, jsonEncode(payload));
  }
}
