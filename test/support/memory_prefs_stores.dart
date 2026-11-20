import 'package:appcotasiptv/features/preferences/data/preferences_store.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:appcotasiptv/features/progress/data/progress_store.dart';
import 'package:appcotasiptv/features/progress/domain/playback_progress.dart';
import 'package:appcotasiptv/features/schedule/data/reminders_store.dart';
import 'package:appcotasiptv/features/schedule/domain/schedule_models.dart';

final class MemoryPreferencesStore implements PreferencesStore {
  UserPreferences value = const UserPreferences();

  @override
  Future<UserPreferences> read() async => value;

  @override
  Future<void> write(UserPreferences preferences) async {
    value = preferences;
  }
}

final class MemoryProgressStore implements ProgressStore {
  Map<String, PlaybackProgressEntry> values = {};

  @override
  Future<Map<String, PlaybackProgressEntry>> readAll() async =>
      Map.of(values);

  @override
  Future<void> writeAll(Map<String, PlaybackProgressEntry> entries) async {
    values = Map.of(entries);
  }
}

final class MemoryRemindersStore implements RemindersStore {
  List<ProgramReminder> values = const [];

  @override
  Future<List<ProgramReminder>> read() async => values;

  @override
  Future<void> write(List<ProgramReminder> reminders) async {
    values = List.of(reminders);
  }
}
