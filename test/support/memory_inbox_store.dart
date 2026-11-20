import 'package:appcotasiptv/features/notifications/data/inbox_store.dart';
import 'package:appcotasiptv/features/notifications/domain/inbox_notification.dart';

final class MemoryInboxStore implements InboxStore {
  List<InboxNotification> values = const [];

  @override
  Future<List<InboxNotification>> read() async => values;

  @override
  Future<void> write(List<InboxNotification> items) async {
    values = List.of(items);
  }
}
