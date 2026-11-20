import 'dart:convert';

import 'package:appcotasiptv/features/schedule/domain/schedule_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class RemindersStore {
  Future<List<ProgramReminder>> read();
  Future<void> write(List<ProgramReminder> reminders);
}

final class SharedRemindersStore implements RemindersStore {
  SharedRemindersStore({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;
  static const _key = 'cotas.reminders.v1';

  Future<SharedPreferences> _ensure() async =>
      _prefs ??= await SharedPreferences.getInstance();

  @override
  Future<List<ProgramReminder>> read() async {
    final prefs = await _ensure();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const [];
      }
      return decoded
          .whereType<Map>()
          .map(
            (item) => ProgramReminder.fromJson(
              item.map((k, v) => MapEntry('$k', v)),
            ),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false);
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> write(List<ProgramReminder> reminders) async {
    final prefs = await _ensure();
    await prefs.setString(
      _key,
      jsonEncode(reminders.map((item) => item.toJson()).toList()),
    );
  }
}
