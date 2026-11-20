import 'dart:convert';

import 'package:appcotasiptv/features/notifications/domain/inbox_notification.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class InboxStore {
  Future<List<InboxNotification>> read();
  Future<void> write(List<InboxNotification> items);
}

final class SharedInboxStore implements InboxStore {
  SharedInboxStore({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;
  static const _key = 'cotas.inbox.v1';

  Future<SharedPreferences> _ensure() async =>
      _prefs ??= await SharedPreferences.getInstance();

  @override
  Future<List<InboxNotification>> read() async {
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
            (item) => InboxNotification.fromJson(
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
  Future<void> write(List<InboxNotification> items) async {
    final prefs = await _ensure();
    await prefs.setString(
      _key,
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }
}
