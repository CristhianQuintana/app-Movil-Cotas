import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_api.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_repository.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/session/data/auth_api.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 10, 23, 12);

  test('acepta ids numéricos en canales (contrato flexible)', () async {
    final store = MemorySessionStore();
    await store.write(
      StoredSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        accessExpiresAt: now.add(const Duration(minutes: 10)),
        tokenType: 'Bearer',
      ),
    );
    final client = MockClient((request) async {
      if (request.url.path == ApiPaths.liveStreams) {
        return jsonResponse({
          'page': 1,
          'limit': 2,
          'total': 1,
          'totalPages': 1,
          'items': [
            {
              'id': 3537,
              'name': '13 C',
              'categoryId': 12,
              'iconUrl': 'http://192.141.98.91/images/a.jpg',
              'year': 2024,
              'rating': 8.1,
            },
          ],
        }, 200);
      }
      return jsonResponse({'code': 'NOT_FOUND'}, 404);
    });
    final catalog = CatalogApi(
      testApiClient(client: client, store: store, now: () => now),
    );

    final live = await catalog.liveStreams(const CatalogQuery(limit: 2));
    expect(live.items.single.id, '3537');
    expect(live.items.single.categoryId, '12');
    expect(live.items.single.year, '2024');
    expect(live.items.single.rating, '8.1');
  });

  test('pagina canales y películas con el contrato real', () async {
    final store = MemorySessionStore();
    await store.write(
      StoredSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        accessExpiresAt: now.add(const Duration(minutes: 10)),
        tokenType: 'Bearer',
      ),
    );
    final client = MockClient((request) async {
      expect(request.headers['authorization'], 'Bearer access-token');
      if (request.url.path == ApiPaths.liveStreams) {
        return jsonResponse({
          'page': 1,
          'limit': 2,
          'total': 2,
          'totalPages': 1,
          'items': [
            {
              'id': '3537',
              'name': '13 C',
              'categoryId': '12',
              'iconUrl': 'http://example.invalid/a.jpg',
              'epgChannelId': 'NEWS13',
            },
          ],
        }, 200);
      }
      if (request.url.path == ApiPaths.vodStreams) {
        return jsonResponse({
          'page': 1,
          'limit': 2,
          'total': 1,
          'totalPages': 1,
          'items': [
            {
              'id': '456',
              'name': '(500) días juntos (2009)',
              'categoryId': '31',
              'categoryIds': ['31'],
              'iconUrl': 'http://example.invalid/b.jpg',
              'containerExtension': 'mp4',
              'rating': '7.3',
              'year': '2009',
            },
          ],
        }, 200);
      }
      return jsonResponse({'code': 'NOT_FOUND'}, 404);
    });
    final config = testConfig();
    final apiClient = testApiClient(
      client: client,
      store: store,
      now: () => now,
    );
    final catalog = CatalogApi(apiClient);

    final live = await catalog.liveStreams(const CatalogQuery(limit: 2));
    final vod = await catalog.vodStreams(const CatalogQuery(limit: 2));

    expect(live.items.single.name, '13 C');
    expect(live.items.single.section, CatalogSection.live);
    expect(vod.items.single.year, '2009');
    expect(vod.items.single.rating, '7.3');
    expect(config.apiBaseUrl.host, '127.0.0.1');
  });

  test('ante 401 renueva la sesión una vez y reintenta el catálogo', () async {
    final store = MemorySessionStore();
    await store.write(
      StoredSession(
        accessToken: 'old-access',
        refreshToken: 'refresh-token',
        accessExpiresAt: now.add(const Duration(minutes: 10)),
        tokenType: 'Bearer',
      ),
    );
    var liveCalls = 0;
    final client = MockClient((request) async {
      if (request.url.path == ApiPaths.refresh) {
        return jsonResponse(authenticatedBody(accessToken: 'new-access'), 200);
      }
      if (request.url.path == ApiPaths.liveCategories) {
        liveCalls += 1;
        if (liveCalls == 1) {
          expect(request.headers['authorization'], 'Bearer old-access');
          return jsonResponse({
            'statusCode': 401,
            'code': 'UNAUTHORIZED',
            'message': 'x',
          }, 401);
        }
        expect(request.headers['authorization'], 'Bearer new-access');
        return jsonResponse({
          'page': 1,
          'limit': 20,
          'total': 1,
          'totalPages': 1,
          'items': [
            {'id': '8', 'name': 'Comedia', 'parentId': null},
          ],
        }, 200);
      }
      return jsonResponse({'code': 'NOT_FOUND'}, 404);
    });
    final apiClient = testApiClient(
      client: client,
      store: store,
      now: () => now,
    );
    final repository = CatalogRepository(
      api: CatalogApi(apiClient),
      auth: AuthRepository(
        api: AuthApi(apiClient, now: () => now),
        store: store,
        deviceIds: const FixedDeviceIdStore('11111111-1111-4111-8111-111111111111'),
        now: () => now,
      ),
    );

    final page = await repository.categories(CatalogSection.live);

    expect(page.items.single.name, 'Comedia');
    expect(await store.read().then((s) => s?.accessToken), 'new-access');
  });
}
