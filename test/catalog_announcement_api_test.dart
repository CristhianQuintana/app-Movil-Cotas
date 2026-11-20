import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_api.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 11, 11, 12);

  test('envía cursores opacos y analiza los tres tipos de anuncio', () async {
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
      expect(request.url.path, ApiPaths.catalogAnnouncements);
      expect(request.url.queryParameters, {
        'limit': '100',
        'since': 'opaque-since+/=',
        'cursor': 'opaque-page+/=',
      });
      expect(request.headers['authorization'], isNotNull);
      return jsonResponse({
        'items': [
          {
            'id': 'announcement-movie',
            'type': 'MOVIE',
            'kind': 'vod',
            'contentId': 'movie-1',
            'title': 'Nueva película',
            'posterUrl': 'https://media.example/movie-poster.jpg',
            'backdropUrl': 'https://media.example/movie-backdrop.jpg',
            'publishedAt': '2026-11-11T10:00:00Z',
            'createdAt': '2026-11-11T11:00:00Z',
            'detectedAt': '2026-11-11T11:00:00Z',
            'available': true,
          },
          {
            'id': 'announcement-series',
            'type': 'SERIES',
            'contentId': 'series-1',
            'createdAt': '2026-11-11T11:01:00Z',
            'available': true,
          },
          {
            'id': 'announcement-episode',
            'type': 'EPISODE',
            'contentId': 'episode-1',
            'seriesId': 'series-1',
            'seasonNumber': 2,
            'episodeNumber': 3,
            'createdAt': '2026-11-11T11:02:00Z',
            'available': true,
          },
        ],
        'hasMore': false,
        'nextCursor': null,
        'syncCursor': 'opaque-final',
      }, 200);
    });
    final apiClient = testApiClient(
      client: client,
      store: store,
      now: () => now,
    );
    final api = CatalogApi(apiClient);

    final page = await api.fetchAnnouncementPage(
      since: 'opaque-since+/=',
      cursor: 'opaque-page+/=',
    );

    expect(page.items.map((item) => item.announcementType).toList(), [
      CatalogAnnouncementType.movie,
      CatalogAnnouncementType.series,
      CatalogAnnouncementType.episode,
    ]);
    expect(page.items.last.seriesId, 'series-1');
    expect(page.items.last.seasonNumber, 2);
    expect(
      page.items.first.posterUrl,
      'https://media.example/movie-poster.jpg',
    );
    expect(
      page.items.first.backdropUrl,
      'https://media.example/movie-backdrop.jpg',
    );
    expect(page.items.first.publishedAt, DateTime.utc(2026, 11, 11, 10));
    expect(page.syncCursor, 'opaque-final');
  });

  test('sin cursor omite since y cursor de la petición', () async {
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
      expect(request.url.queryParameters, {'limit': '100'});
      return jsonResponse({
        'items': [],
        'hasMore': false,
        'nextCursor': null,
        'syncCursor': 'first-cursor',
      }, 200);
    });
    final api = CatalogApi(
      testApiClient(client: client, store: store, now: () => now),
    );

    final page = await api.fetchAnnouncementPage();

    expect(page.items, isEmpty);
    expect(page.syncCursor, 'first-cursor');
  });

  test('anuncios tipados permiten distinguir películas de series', () async {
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
      expect(request.url.path, ApiPaths.catalogAnnouncements);
      return jsonResponse({
        'items': [
          {
            'type': 'MOVIE',
            'contentId': 'movie-1',
            'createdAt': '2026-11-11T11:00:00Z',
          },
          {
            'type': 'SERIES',
            'contentId': 'series-1',
            'createdAt': '2026-11-11T11:00:00Z',
          },
        ],
      }, 200);
    });
    final api = CatalogApi(
      testApiClient(client: client, store: store, now: () => now),
    );

    final announcements = await api.fetchAnnouncements();

    expect(announcements.map((item) => item.announcementType), [
      CatalogAnnouncementType.movie,
      CatalogAnnouncementType.series,
    ]);
  });

  test('propaga Retry-After de respuestas 429', () async {
    final store = MemorySessionStore();
    await store.write(
      StoredSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        accessExpiresAt: now.add(const Duration(minutes: 10)),
        tokenType: 'Bearer',
      ),
    );
    final client = MockClient((_) async {
      return jsonResponse(
        {'code': 'RATE_LIMITED'},
        429,
        headers: {'retry-after': '120'},
      );
    });
    final api = CatalogApi(
      testApiClient(client: client, store: store, now: () => now),
    );

    await expectLater(
      api.fetchAnnouncementPage(),
      throwsA(
        isA<ApiFailure>().having(
          (failure) => failure.retryAfter,
          'retryAfter',
          const Duration(seconds: 120),
        ),
      ),
    );
  });
}
