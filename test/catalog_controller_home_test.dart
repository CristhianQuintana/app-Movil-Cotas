import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';
import 'support/sync_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Home integra anuncios recientes sin duplicar y conserva canales',
    () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime.utc(2026, 11, 13, 12);
      final store = MemorySessionStore();
      await store.write(
        StoredSession(
          accessToken: 'access-token',
          refreshToken: 'refresh-token',
          accessExpiresAt: now.add(const Duration(minutes: 10)),
          tokenType: 'Bearer',
        ),
      );
      final dependencies = testDependencies(
        store: store,
        now: () => now,
        client: SyncClient((request) {
          switch (request.url.path) {
            case ApiPaths.liveCategories:
            case ApiPaths.vodCategories:
            case ApiPaths.seriesCategories:
              return jsonResponse(catalogPageBody(items: []), 200);
            case ApiPaths.liveStreams:
              return jsonResponse(
                catalogPageBody(
                  items: [
                    {
                      'id': 'channel-1',
                      'name': 'Canal reciente',
                      'iconUrl': null,
                    },
                  ],
                ),
                200,
              );
            case ApiPaths.vodStreams:
              return jsonResponse(
                catalogPageBody(
                  items: [
                    {'id': 'movie-1', 'name': 'Película catálogo'},
                  ],
                ),
                200,
              );
            case ApiPaths.series:
              return jsonResponse(
                catalogPageBody(
                  items: [
                    {'id': 'series-1', 'name': 'Serie catálogo'},
                  ],
                ),
                200,
              );
            case ApiPaths.catalogAnnouncements:
              return jsonResponse({
                'items': [
                  {
                    'type': 'MOVIE',
                    'contentId': 'movie-1',
                    'title': 'Película anunciada',
                    'posterUrl': 'https://media.example/movie.jpg',
                    'createdAt': now.toIso8601String(),
                  },
                  {
                    'type': 'SERIES',
                    'contentId': 'series-new',
                    'title': 'Serie anunciada',
                    'posterUrl': 'https://media.example/series.jpg',
                    'createdAt': now.toIso8601String(),
                  },
                ],
              }, 200);
            default:
              return jsonResponse({'code': 'NOT_FOUND'}, 404);
          }
        }),
      );

      await dependencies.catalogController.refreshHome();

      final rails = dependencies.catalogController.homeFeed.rails;
      final movies = rails.singleWhere((rail) => rail.id == 'vod-featured');
      final series = rails.singleWhere((rail) => rail.id == 'series-featured');
      final channels = rails.singleWhere((rail) => rail.id == 'live-featured');
      expect(movies.items.where((item) => item.id == 'movie-1'), hasLength(1));
      expect(movies.items.first.name, 'Película anunciada');
      expect(movies.items.first.isNew, isTrue);
      expect(series.items.first.id, 'series-new');
      expect(series.items.first.isNew, isFalse);
      expect(channels.items.single.id, 'channel-1');
      expect(channels.items.single.isNew, isFalse);

      await dependencies.catalogController.refreshHome();
      final refreshedMovies = dependencies.catalogController.homeFeed.rails
          .singleWhere((rail) => rail.id == 'vod-featured');
      expect(
        refreshedMovies.items.where((item) => item.id == 'movie-1'),
        hasLength(1),
      );
    },
  );
}
