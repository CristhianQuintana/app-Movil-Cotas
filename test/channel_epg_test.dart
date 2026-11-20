import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_api.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_repository.dart';
import 'package:appcotasiptv/features/session/data/auth_api.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';
import 'support/sync_client.dart';

void main() {
  final now = DateTime.utc(2026, 10, 29, 15, 30);

  test('parsea EPG de canal con now, next e items', () async {
    final store = MemorySessionStore();
    await store.write(
      StoredSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        accessExpiresAt: now.add(const Duration(minutes: 10)),
        tokenType: 'Bearer',
      ),
    );
    final client = SyncClient((request) {
      expect(request.url.path, ApiPaths.liveStreamEpg('101'));
      expect(request.url.queryParameters['limit'], '24');
      return jsonResponse({
        'streamId': '101',
        'generatedAt': '2026-10-29T15:30:00.000Z',
        'now': {
          'id': '2',
          'title': 'Noticias mediodía',
          'description': 'Resumen',
          'start': '2026-10-29 15:00:00',
          'end': '2026-10-29 16:00:00',
          'startAt': '2026-10-29T15:00:00.000Z',
          'endAt': '2026-10-29T16:00:00.000Z',
        },
        'next': {
          'id': '3',
          'title': 'Deportes',
          'description': null,
          'start': null,
          'end': null,
          'startAt': '2026-10-29T16:00:00.000Z',
          'endAt': '2026-10-29T17:00:00.000Z',
        },
        'items': [
          {
            'id': '2',
            'title': 'Noticias mediodía',
            'description': 'Resumen',
            'start': '2026-10-29 15:00:00',
            'end': '2026-10-29 16:00:00',
            'startAt': '2026-10-29T15:00:00.000Z',
            'endAt': '2026-10-29T16:00:00.000Z',
          },
          {
            'id': '3',
            'title': 'Deportes',
            'description': null,
            'start': null,
            'end': null,
            'startAt': '2026-10-29T16:00:00.000Z',
            'endAt': '2026-10-29T17:00:00.000Z',
          },
        ],
      }, 200);
    });
    final apiClient = testApiClient(
      client: client,
      store: store,
      now: () => now,
    );
    final repo = CatalogRepository(
      api: CatalogApi(apiClient),
      auth: AuthRepository(
        api: AuthApi(apiClient, now: () => now),
        store: store,
        deviceIds: const FixedDeviceIdStore('11111111-1111-4111-8111-111111111111'),
        now: () => now,
      ),
    );

    final guide = await repo.channelEpg('101');
    expect(guide.streamId, '101');
    expect(guide.now?.title, 'Noticias mediodía');
    expect(guide.next?.title, 'Deportes');
    expect(guide.items, hasLength(2));
    expect(
      guide.now!.progressPercent(DateTime.utc(2026, 10, 29, 15, 30)),
      50,
    );
  });

  test('parsea lote EPG omitiendo estructura vacía válida', () async {
    final store = MemorySessionStore();
    await store.write(
      StoredSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        accessExpiresAt: now.add(const Duration(minutes: 10)),
        tokenType: 'Bearer',
      ),
    );
    final client = SyncClient((request) {
      expect(request.url.path, ApiPaths.liveEpgBatch);
      expect(request.url.queryParameters['streamIds'], '101,102');
      return jsonResponse({
        'generatedAt': '2026-10-29T15:30:00.000Z',
        'channels': [
          {
            'streamId': '101',
            'generatedAt': '2026-10-29T15:30:00.000Z',
            'now': null,
            'next': null,
            'items': [],
          },
        ],
      }, 200);
    });
    final apiClient = testApiClient(
      client: client,
      store: store,
      now: () => now,
    );
    final repo = CatalogRepository(
      api: CatalogApi(apiClient),
      auth: AuthRepository(
        api: AuthApi(apiClient, now: () => now),
        store: store,
        deviceIds: const FixedDeviceIdStore('11111111-1111-4111-8111-111111111111'),
        now: () => now,
      ),
    );

    final batch = await repo.liveEpgBatch(const ['101', '102']);
    expect(batch.channels, hasLength(1));
    expect(batch.channels.first.isEmpty, isTrue);
  });
}
