import 'dart:convert';

import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class PreferencesStore {
  Future<UserPreferences> read();
  Future<void> write(UserPreferences preferences);
}

final class SharedPreferencesStore implements PreferencesStore {
  SharedPreferencesStore({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;
  static const _key = 'cotas.user_preferences.v1';

  Future<SharedPreferences> _ensure() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<UserPreferences> read() async {
    final prefs = await _ensure();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      return const UserPreferences();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return UserPreferences.fromJson(Map<String, Object?>.from(decoded));
      }
      if (decoded is Map) {
        return UserPreferences.fromJson(
          decoded.map((key, value) => MapEntry('$key', value)),
        );
      }
    } on Object {
      // Preferencias corruptas: volver a defaults.
    }
    return const UserPreferences();
  }

  @override
  Future<void> write(UserPreferences preferences) async {
    final prefs = await _ensure();
    await prefs.setString(_key, jsonEncode(preferences.toJson()));
  }
}
