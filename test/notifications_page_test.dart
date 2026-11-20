import 'package:appcotasiptv/features/notifications/application/inbox_controller.dart';
import 'package:appcotasiptv/features/notifications/data/inbox_store.dart';
import 'package:appcotasiptv/features/notifications/domain/inbox_notification.dart';
import 'package:appcotasiptv/features/notifications/presentation/notifications_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';
import 'support/sync_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('entrar a Notificaciones marca como leídas y lo persiste', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final dependencies = testDependencies(
      client: SyncClient((_) => jsonResponse({'code': 'NOT_FOUND'}, 404)),
    );
    final store = SharedInboxStore();
    final inbox = InboxController(store);
    await inbox.load(userId: 'user-a');
    await inbox.add(
      InboxNotification(
        id: 'announcement-1',
        title: 'Nueva película',
        body: 'Película de prueba',
        createdAt: DateTime.utc(2026, 11, 13),
        kind: InboxNotificationKind.announcement,
        announcementType: 'MOVIE',
        posterUrl: null,
        backdropUrl: null,
      ),
    );
    expect(inbox.unreadCount, 1);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: NotificationsPage(
          inbox: inbox,
          catalogRepository: dependencies.catalogRepository,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));

    expect(inbox.unreadCount, 0);
    expect(find.text('PELÍCULA'), findsOneWidget);
    expect(find.text('Película de prueba'), findsOneWidget);
    expect(find.byIcon(Icons.movie_outlined), findsOneWidget);

    final restored = InboxController(store);
    await restored.load(userId: 'user-a');
    expect(restored.unreadCount, 0);
    expect(restored.items.single.read, isTrue);

    await inbox.add(
      InboxNotification(
        id: 'announcement-2',
        title: 'Nueva serie',
        body: 'Serie de prueba',
        createdAt: DateTime.utc(2026, 11, 13),
        kind: InboxNotificationKind.announcement,
        announcementType: 'SERIES',
      ),
    );
    expect(inbox.unreadCount, 1);
    final afterNewArrival = InboxController(SharedInboxStore());
    await afterNewArrival.load(userId: 'user-a');
    expect(afterNewArrival.unreadCount, 1);
    expect(
      afterNewArrival.items
          .singleWhere((item) => item.id == 'announcement-1')
          .read,
      isTrue,
    );
  });
}
