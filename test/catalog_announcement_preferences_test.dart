import 'dart:convert';

import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/preferences/application/preferences_controller.dart';
import 'package:appcotasiptv/features/preferences/data/preferences_api.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 11, 11, 12);

  test(
    'las preferencias de catálogo se conservan locales y no se envían',
    () async {
      final session = MemorySessionStore();
      await session.write(
        StoredSession(
          accessToken: 'access-token',
          refreshToken: 'refresh-token',
          accessExpiresAt: now.add(const Duration(minutes: 10)),
          tokenType: 'Bearer',
        ),
      );
      final local = const UserPreferences().copyWith(
        notifications: {
          ...const UserPreferences().notifications,
          NotificationCategory.newMovies: false,
          NotificationCategory.newEpisodes: false,
        },
      );
      final preferencesStore = MemoryPreferencesStore()..value = local;
      final client = MockClient((request) async {
        if (request.url.path == ApiPaths.preferences &&
            request.method == 'GET') {
          return jsonResponse({
            'themeMode': 'dark',
            'language': 'en',
            'notifications': {'newMovies': true, 'newEpisodes': true},
          }, 200);
        }
        if (request.url.path == ApiPaths.preferences &&
            request.method == 'PUT') {
          final body = jsonDecode(request.body) as Map<String, Object?>;
          expect(body.containsKey('notifications'), isFalse);
          return jsonResponse(body, 200);
        }
        return jsonResponse({'code': 'NOT_FOUND'}, 404);
      });
      final apiClient = testApiClient(
        client: client,
        store: session,
        now: () => now,
      );
      final controller = PreferencesController(
        store: preferencesStore,
        api: PreferencesApi(apiClient),
      );

      await controller.load();
      expect(
        controller.preferences.isNotificationEnabled(
          NotificationCategory.newMovies,
        ),
        isFalse,
      );
      expect(
        controller.preferences.isNotificationEnabled(
          NotificationCategory.newEpisodes,
        ),
        isFalse,
      );
      await controller.setNotification(NotificationCategory.newSeries, false);
      expect(
        controller.preferences.isNotificationEnabled(
          NotificationCategory.newSeries,
        ),
        isFalse,
      );
    },
  );
}
