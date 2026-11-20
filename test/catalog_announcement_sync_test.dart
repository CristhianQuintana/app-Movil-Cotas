import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/notifications/application/catalog_announcement_sync.dart';
import 'package:appcotasiptv/features/notifications/application/inbox_controller.dart';
import 'package:appcotasiptv/features/notifications/data/catalog_announcement_store.dart';
import 'package:appcotasiptv/features/notifications/domain/inbox_notification.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/memory_inbox_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var now = DateTime.utc(2026, 11, 11, 12);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    now = DateTime.utc(2026, 11, 11, 12);
  });

  test('primera sincronización pagina en silencio y guarda cursor', () async {
    final requests = <(String?, String?)>[];
    final inboxStore = MemoryInboxStore();
    final inbox = InboxController(inboxStore);
    await inbox.load(userId: 'user-a');
    final localStore = CatalogAnnouncementStore(now: () => now);
    final notifications = _FakeCatalogNotifications();
    final sync = CatalogAnnouncementSync(
      store: localStore,
      inbox: inbox,
      notifications: notifications,
      readPreferences: () => const UserPreferences(),
      fetchPage: ({String? since, String? cursor}) async {
        requests.add((since, cursor));
        if (cursor == null) {
          return _page(
            [_announcement('movie-a', 'MOVIE', 'movie-1')],
            hasMore: true,
            nextCursor: 'opaque/page+A',
            syncCursor: 'high-watermark',
          );
        }
        return _page([
          _announcement('series-a', 'SERIES', 'series-1'),
        ], syncCursor: 'high-watermark');
      },
    );

    await sync.sync(userId: 'user-a');

    expect(requests, [(null, null), (null, 'opaque/page+A')]);
    expect(await localStore.readSyncCursor('user-a'), 'high-watermark');
    expect(notifications.shown, isEmpty);
    expect(inbox.items, hasLength(2));
    expect(inbox.items.every((item) => item.read), isTrue);
    expect(await localStore.readProcessedIds('user-a'), {
      'movie-a',
      'series-a',
    });
  });

  test('respuesta vacía confirma el cursor sin emitir avisos', () async {
    final localStore = CatalogAnnouncementStore(now: () => now);
    final inbox = InboxController(MemoryInboxStore());
    await inbox.load(userId: 'user-a');
    final notifications = _FakeCatalogNotifications();
    final sync = CatalogAnnouncementSync(
      store: localStore,
      inbox: inbox,
      notifications: notifications,
      readPreferences: () => const UserPreferences(),
      fetchPage: ({String? since, String? cursor}) async =>
          _page(const [], syncCursor: 'empty-cursor'),
    );

    await sync.sync(userId: 'user-a');

    expect(await localStore.readSyncCursor('user-a'), 'empty-cursor');
    expect(inbox.items, isEmpty);
    expect(notifications.shown, isEmpty);
  });

  test('sincronización posterior avisa y deduplica por UUID', () async {
    final localStore = CatalogAnnouncementStore(now: () => now);
    await localStore.commitSyncCursor('user-a', 'old-cursor');
    final inbox = InboxController(MemoryInboxStore());
    await inbox.load(userId: 'user-a');
    final notifications = _FakeCatalogNotifications();
    final requests = <(String?, String?)>[];
    final sync = CatalogAnnouncementSync(
      store: localStore,
      inbox: inbox,
      notifications: notifications,
      readPreferences: () => const UserPreferences(),
      fetchPage: ({String? since, String? cursor}) async {
        requests.add((since, cursor));
        return _page([
          _announcement('movie-a', 'MOVIE', 'movie-1'),
          _announcement('series-a', 'SERIES', 'series-1'),
          _announcement(
            'episode-a',
            'EPISODE',
            'episode-1',
            seriesId: 'series-1',
            seasonNumber: 2,
            episodeNumber: 3,
          ),
        ], syncCursor: 'new-cursor');
      },
    );

    await sync.sync(userId: 'user-a');

    expect(requests, [('old-cursor', null)]);
    expect(notifications.shown.map((item) => item.id), {
      'movie-a',
      'series-a',
      'episode-a',
    });
    expect(inbox.items, hasLength(3));
    expect(inbox.items.every((item) => !item.read), isTrue);
    expect(inbox.items.first.posterUrl, 'https://media.example/poster.jpg');
    expect(inbox.items.first.backdropUrl, 'https://media.example/backdrop.jpg');
    expect(inbox.items.first.publishedAt, DateTime.utc(2026, 11, 10));
    expect(await localStore.readSyncCursor('user-a'), 'new-cursor');
    now = now.add(const Duration(minutes: 16));
    await sync.sync(userId: 'user-a');
    expect(notifications.shown, hasLength(3));
  });

  test('preferencia desactivada conserva el anuncio sin notificar', () async {
    final localStore = CatalogAnnouncementStore(now: () => now);
    await localStore.commitSyncCursor('user-a', 'old-cursor');
    final inbox = InboxController(MemoryInboxStore());
    await inbox.load(userId: 'user-a');
    final notifications = _FakeCatalogNotifications();
    final preferences = const UserPreferences().copyWith(
      notifications: {
        ...const UserPreferences().notifications,
        NotificationCategory.newSeries: false,
      },
    );
    final sync = CatalogAnnouncementSync(
      store: localStore,
      inbox: inbox,
      notifications: notifications,
      readPreferences: () => preferences,
      fetchPage: ({String? since, String? cursor}) async => _page([
        _announcement('series-a', 'SERIES', 'series-1'),
      ], syncCursor: 'new-cursor'),
    );

    await sync.sync(userId: 'user-a');

    expect(notifications.shown, isEmpty);
    expect(inbox.items.single.body, 'series-1');
    expect(await localStore.readProcessedIds('user-a'), contains('series-a'));
  });

  test('permiso denegado guarda la novedad en inbox y avanza cursor', () async {
    final localStore = CatalogAnnouncementStore(now: () => now);
    await localStore.commitSyncCursor('user-a', 'old-cursor');
    final inbox = InboxController(MemoryInboxStore());
    await inbox.load(userId: 'user-a');
    final notifications = _FakeCatalogNotifications()..permission = false;
    final sync = CatalogAnnouncementSync(
      store: localStore,
      inbox: inbox,
      notifications: notifications,
      readPreferences: () => const UserPreferences(),
      fetchPage: ({String? since, String? cursor}) async => _page([
        _announcement('movie-a', 'MOVIE', 'movie-1'),
      ], syncCursor: 'new-cursor'),
    );

    await sync.sync(userId: 'user-a');

    expect(inbox.items.single.read, isFalse);
    expect(notifications.shown, isEmpty);
    expect(await localStore.readSyncCursor('user-a'), 'new-cursor');
  });

  test('falla una página y mantiene el cursor anterior', () async {
    final localStore = CatalogAnnouncementStore(now: () => now);
    await localStore.commitSyncCursor('user-a', 'old-cursor');
    final inbox = InboxController(MemoryInboxStore());
    await inbox.load(userId: 'user-a');
    final sync = CatalogAnnouncementSync(
      store: localStore,
      inbox: inbox,
      notifications: _FakeCatalogNotifications(),
      readPreferences: () => const UserPreferences(),
      fetchPage: ({String? since, String? cursor}) async {
        if (cursor == null) {
          return _page(
            [_announcement('movie-a', 'MOVIE', 'movie-1')],
            hasMore: true,
            nextCursor: 'next',
            syncCursor: 'new-cursor',
          );
        }
        throw StateError('offline');
      },
    );

    await expectLater(sync.sync(userId: 'user-a'), throwsStateError);

    expect(await localStore.readSyncCursor('user-a'), 'old-cursor');
  });

  test('más de cinco avisos se agrupan sin descartar los elementos', () async {
    final localStore = CatalogAnnouncementStore(now: () => now);
    await localStore.commitSyncCursor('user-a', 'old-cursor');
    final inbox = InboxController(MemoryInboxStore());
    await inbox.load(userId: 'user-a');
    final notifications = _FakeCatalogNotifications();
    final sync = CatalogAnnouncementSync(
      store: localStore,
      inbox: inbox,
      notifications: notifications,
      readPreferences: () => const UserPreferences(),
      fetchPage: ({String? since, String? cursor}) async => _page([
        for (var index = 0; index < 6; index++)
          _announcement('movie-$index', 'MOVIE', 'Película $index'),
      ], syncCursor: 'new-cursor'),
    );

    await sync.sync(userId: 'user-a');

    expect(notifications.shown, isEmpty);
    expect(notifications.summaries, [('MOVIE', 6)]);
    expect(inbox.items, hasLength(6));
    expect(await localStore.readProcessedIds('user-a'), hasLength(6));
  });

  test('cursor y deduplicación están aislados por usuario', () async {
    final localStore = CatalogAnnouncementStore(now: () => now);
    await localStore.commitSyncCursor('user-a', 'cursor-a');
    await localStore.markProcessed('user-a', ['announcement-a']);

    expect(await localStore.readSyncCursor('user-b'), isNull);
    expect(await localStore.readProcessedIds('user-b'), isEmpty);
    expect(await localStore.readSyncCursor('user-a'), 'cursor-a');
  });

  test('la bandeja de anuncios tampoco mezcla cuentas', () async {
    final inboxStore = MemoryInboxStore()
      ..values = [
        _inboxItem('a-only', 'user-a'),
        _inboxItem('b-only', 'user-b'),
      ];
    final inbox = InboxController(inboxStore);
    await inbox.load(userId: 'user-a');
    expect(inbox.items.map((item) => item.id), ['a-only']);
    await inbox.add(_inboxItem('a-new', 'user-a'));
    await inbox.load(userId: 'user-b');
    expect(inbox.items.map((item) => item.id), ['b-only']);
    expect(inboxStore.values.map((item) => item.id), contains('a-new'));
  });

  test('el detalle 404 se conserva como anuncio no vigente', () async {
    final inboxStore = MemoryInboxStore();
    final inbox = InboxController(inboxStore);
    await inbox.load(userId: 'user-a');
    await inbox.add(
      _inboxItem('catalog-announcement-announcement-a', 'user-a'),
    );

    await inbox.markCatalogUnavailable('announcement-a');

    expect(inbox.items.single.available, isFalse);
    final restored = InboxController(inboxStore);
    await restored.load(userId: 'user-a');
    expect(restored.items.single.available, isFalse);
  });

  test('limita los UUID procesados a la retención configurada', () async {
    final localStore = CatalogAnnouncementStore(now: () => now);
    await localStore.markProcessed(
      'user-a',
      List.generate(CatalogAnnouncementStore.maxProcessedIds + 5, (i) => '$i'),
    );

    final retained = await localStore.readProcessedIds('user-a');

    expect(retained, hasLength(CatalogAnnouncementStore.maxProcessedIds));
    expect(retained, isNot(contains('0')));
    expect(
      retained,
      contains('${CatalogAnnouncementStore.maxProcessedIds + 4}'),
    );
  });

  test('backoff impide sincronizaciones con menos de 45 segundos', () async {
    final localStore = CatalogAnnouncementStore(now: () => now);
    await localStore.recordAttempt('user-a');
    expect(await localStore.canSync('user-a'), isFalse);
    now = now.add(const Duration(seconds: 45));
    expect(await localStore.canSync('user-a'), isTrue);
  });

  test('Retry-After extiende el backoff mínimo', () async {
    final localStore = CatalogAnnouncementStore(now: () => now);
    await localStore.recordAttempt('user-a');
    await localStore.recordFailure(
      'user-a',
      retryAfter: const Duration(minutes: 45),
    );

    now = now.add(const Duration(minutes: 30));
    expect(await localStore.canSync('user-a'), isFalse);
    now = now.add(const Duration(minutes: 15));
    expect(await localStore.canSync('user-a'), isTrue);
  });
}

CatalogAnnouncementPage _page(
  List<CatalogAnnouncement> items, {
  bool hasMore = false,
  String? nextCursor,
  String? syncCursor = 'cursor',
}) => CatalogAnnouncementPage(
  items: items,
  hasMore: hasMore,
  nextCursor: nextCursor,
  syncCursor: syncCursor,
);

CatalogAnnouncement _announcement(
  String id,
  String type,
  String contentId, {
  String? seriesId,
  int? seasonNumber,
  int? episodeNumber,
}) => CatalogAnnouncement(
  id: id,
  type: type,
  contentId: contentId,
  title: contentId,
  createdAt: DateTime.utc(2026, 11, 11),
  posterUrl: 'https://media.example/poster.jpg',
  backdropUrl: 'https://media.example/backdrop.jpg',
  publishedAt: DateTime.utc(2026, 11, 10),
  seriesId: seriesId,
  seasonNumber: seasonNumber,
  episodeNumber: episodeNumber,
);

InboxNotification _inboxItem(String id, String ownerId) => InboxNotification(
  id: id,
  title: 'Nueva película',
  body: id,
  createdAt: DateTime.utc(2026, 11, 11),
  kind: InboxNotificationKind.announcement,
  ownerId: ownerId,
);

final class _FakeCatalogNotifications
    implements CatalogAnnouncementNotifications {
  bool permission = true;
  final List<CatalogAnnouncement> shown = [];
  final List<(String, int)> summaries = [];

  @override
  Future<bool> canShowCatalogNotifications() async => permission;

  @override
  Future<void> showCatalogNotification({
    required CatalogAnnouncement announcement,
    required String title,
    required String body,
  }) async {
    shown.add(announcement);
  }

  @override
  Future<void> showCatalogSummary({
    required String type,
    required int count,
    required String syncCursor,
  }) async {
    summaries.add((type, count));
  }
}
