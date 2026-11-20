import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_api.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_repository.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/session/data/auth_api.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';
import 'support/sync_client.dart';

void main() {
  final now = DateTime.utc(2026, 10, 28, 12);

  test('parsea detalle de película con sinopsis', () async {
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
      expect(request.url.path, ApiPaths.vodStream('456'));
      return jsonResponse({
        'id': '456',
        'name': 'Pelicula Demo',
        'categoryIds': ['8'],
        'posterUrl': 'https://cdn.test/poster.jpg',
        'plot': 'Una historia de prueba.',
        'year': '2024',
        'duration': '01:40:00',
        'genre': 'Drama',
        'cast': null,
        'director': null,
        'rating': '8',
        'extension': 'mp4',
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

    final details = await repo.details(
      const CatalogItem(
        id: '456',
        name: 'Pelicula Demo',
        section: CatalogSection.vod,
      ),
    );

    expect(details.description, 'Una historia de prueba.');
    expect(details.year, '2024');
    expect(details.genre, 'Drama');
  });

  test('parsea serie con temporadas y episodios', () async {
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
      expect(request.url.path, ApiPaths.seriesDetails('97'));
      return jsonResponse({
        'id': '97',
        'name': 'Serie Demo',
        'categoryIds': ['8'],
        'posterUrl': null,
        'plot': 'Serie de prueba.',
        'year': '2025',
        'rating': '9',
        'genre': null,
        'cast': null,
        'director': null,
        'seasons': [
          {
            'number': 1,
            'name': 'Temporada 1',
            'episodeCount': 2,
            'posterUrl': null,
          },
        ],
        'episodes': [
          {
            'id': 'e1',
            'seasonNumber': 1,
            'episodeNumber': 1,
            'name': 'Inicio',
            'plot': 'Capítulo uno',
            'duration': null,
            'posterUrl': null,
            'extension': null,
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

    final details = await repo.details(
      const CatalogItem(
        id: '97',
        name: 'Serie Demo',
        section: CatalogSection.series,
      ),
    );

    expect(details.seasons, hasLength(1));
    expect(details.episodes, hasLength(1));
    expect(details.episodes.first.name, 'Inicio');
  });
}
