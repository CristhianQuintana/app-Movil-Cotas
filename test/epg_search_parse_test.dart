import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/schedule/data/schedule_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 11, 3, 12);

  test('parsea hits EPG con ids numéricos y startAt epoch', () async {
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
      expect(request.url.path, ApiPaths.liveEpgSearch);
      expect(request.url.queryParameters['q'], 'noti');
      return jsonResponse({
        'page': 1,
        'limit': 5,
        'total': 1,
        'items': [
          {
            'title': 'Noticiero',
            'streamId': 3537,
            'channelName': 'Canal X',
            'programId': 99,
            'startAt': 1798761599,
            'endAt': '2026-12-31T22:00:00.000Z',
            'status': 'upcoming',
            'description': 123,
          },
        ],
      }, 200);
    });
    final api = ScheduleApi(
      testApiClient(client: client, store: store, now: () => now),
    );

    final hits = await api.searchPrograms('noti', limit: 5);
    expect(hits, hasLength(1));
    expect(hits.single.channelId, '3537');
    expect(hits.single.title, 'Noticiero');
    expect(hits.single.startAt, isNotNull);
    expect(hits.single.description, isNull);
  });
}
