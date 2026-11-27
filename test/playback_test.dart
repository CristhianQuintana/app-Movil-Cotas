import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/config/app_config.dart';
import 'package:appcotasiptv/features/iptv/data/xtream_client.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/logging/safe_logger.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/playback/application/playback_controller.dart';
import 'package:appcotasiptv/features/playback/data/playback_api.dart';
import 'package:appcotasiptv/features/playback/data/playback_repository.dart';
import 'package:appcotasiptv/features/playback/domain/playback_models.dart';
import 'package:appcotasiptv/features/session/data/auth_api.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 10, 26, 12);

  Map<String, Object?> authorizedBody({
    String streamUrl =
        'http://10.10.0.31:3100/api/v1/playback/media/ticket-demo',
    Object streamId = '3537',
    String? title = '13 C',
  }) {
    return {
      'contentType': 'live',
      'streamId': streamId,
      if (title != null) 'title': title,
      'delivery': 'direct',
      'protocolHint': 'hls',
      'streamUrl': streamUrl,
      'expiresAt': null,
      'accessMaterialEmbedded': true,
    };
  }

  test('autoriza live y no expone la URL en toString ni en logs', () async {
    final store = MemorySessionStore();
    await store.write(
      StoredSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        accessExpiresAt: now.add(const Duration(minutes: 10)),
        tokenType: 'Bearer',
      ),
    );
    final logs = <String>[];
    final client = MockClient((request) async {
      expect(request.url.path, ApiPaths.playbackAuthorizations);
      expect(request.method, 'POST');
      return jsonResponse(authorizedBody(), 200);
    });
    final apiClient = testApiClient(
      client: client,
      store: store,
      logger: SafeLogger(enabled: true, sink: logs.add),
    );
    final controller = PlaybackController(
      PlaybackRepository(
        api: PlaybackApi(apiClient),
        auth: AuthRepository(
          api: AuthApi(apiClient, now: () => now),
          store: store,
          deviceIds: const FixedDeviceIdStore('11111111-1111-4111-8111-111111111111'),
          now: () => now,
        ),
      ),
    );

    final granted = await controller.authorize(
      const PlaybackRequest(
        contentType: PlaybackContentType.live,
        streamId: '3537',
        title: '13 C',
      ),
    );

    expect(granted, isNotNull);
    expect(granted!.protocolHint, 'hls');
    expect(granted.streamUrl.path, contains('/playback/media/'));
    expect(granted.streamUrl.host, '10.10.0.31');
    // toString de autorización no debe volcar la URL completa del ticket.
    expect(granted.toString(), isNot(contains('ticket-demo')));
    expect(granted.toString(), isNot(contains('/playback/media/')));
    expect(logs.join('\n'), isNot(contains('ticket-demo')));
    final headers = await controller.playerHeaders(granted.streamUrl);
    // Ticket opaco en la URL; el player no envía JWT al proxy de media.
    expect(headers.containsKey('Authorization'), isFalse);
    controller.clear();
    expect(controller.authorization, isNull);
  });

  test('authorize body no envía title; acepta streamId numérico', () async {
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
      expect(request.url.path, ApiPaths.playbackAuthorizations);
      final body = request.body;
      expect(body.contains('"title"'), isFalse);
      expect(body.contains('"contentType":"live"'), isTrue);
      expect(body.contains('"streamId":"3537"'), isTrue);
      return jsonResponse(
        authorizedBody(streamId: 3537, title: null),
        200,
      );
    });
    final apiClient = testApiClient(client: client, store: store, now: () => now);
    final controller = PlaybackController(
      PlaybackRepository(
        api: PlaybackApi(apiClient),
        auth: AuthRepository(
          api: AuthApi(apiClient, now: () => now),
          store: store,
          deviceIds: const FixedDeviceIdStore('11111111-1111-4111-8111-111111111111'),
          now: () => now,
        ),
      ),
    );

    final granted = await controller.authorize(
      const PlaybackRequest(
        contentType: PlaybackContentType.live,
        streamId: '3537',
        title: '13 C',
      ),
    );
    expect(granted, isNotNull);
    expect(granted!.streamId, '3537');
    expect(granted.title, '13 C');
  });

  test('un rechazo del backend no deja autorización lista', () async {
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
      return jsonResponse({
        'statusCode': 502,
        'code': 'PLAYBACK_REFERENCE_REJECTED',
        'message': 'x',
      }, 502);
    });
    final apiClient = testApiClient(client: client, store: store);
    final controller = PlaybackController(
      PlaybackRepository(
        api: PlaybackApi(apiClient),
        auth: AuthRepository(
          api: AuthApi(apiClient, now: () => now),
          store: store,
          deviceIds: const FixedDeviceIdStore('11111111-1111-4111-8111-111111111111'),
          now: () => now,
        ),
      ),
    );

    final granted = await controller.authorize(
      const PlaybackRequest(
        contentType: PlaybackContentType.vod,
        streamId: '456',
        title: 'Demo',
      ),
    );

    expect(granted, isNull);
    expect(controller.phase, PlaybackPhase.failure);
    expect(controller.authorization, isNull);
    expect(
      controller.message,
      messageForApiCode('PLAYBACK_REFERENCE_REJECTED'),
    );
  });

  test('la línea demo reproduce el archivo del panel si el ticket falla', () async {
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
      return jsonResponse({
        'statusCode': 502,
        'code': 'PLAYBACK_REFERENCE_REJECTED',
        'message': 'x',
      }, 502);
    });
    final apiClient = testApiClient(client: client, store: store);
    final controller = PlaybackController(
      PlaybackRepository(
        api: PlaybackApi(apiClient),
        auth: AuthRepository(
          api: AuthApi(apiClient, now: () => now),
          store: store,
          deviceIds: const FixedDeviceIdStore('11111111-1111-4111-8111-111111111111'),
          now: () => now,
        ),
        isDemoLine: () => true,
        demoStreams: XtreamClient(client),
      ),
    );

    final granted = await controller.authorize(
      const PlaybackRequest(
        contentType: PlaybackContentType.vod,
        streamId: '1',
        title: 'Video Demo',
      ),
    );

    expect(granted, isNotNull);
    expect(granted!.streamUrl.host, AppConfig.demoPanelOrigin.host);
    expect(granted.streamUrl.pathSegments, contains('movie'));
    expect(granted.streamUrl.pathSegments.last, '1.mp4');
    expect(granted.protocolHint, 'progressive');
    expect(granted.toString(), isNot(contains(AppConfig.demoLinePassword)));
  });

  test(
    'una URL de stream inválida se rechaza como respuesta malformada',
    () async {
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
        return jsonResponse(authorizedBody(streamUrl: 'not-a-url'), 200);
      });
      final apiClient = testApiClient(client: client, store: store);
      final api = PlaybackApi(apiClient);

      await expectLater(
        () => api.authorize(
          const PlaybackRequest(
            contentType: PlaybackContentType.live,
            streamId: '3537',
            title: '13 C',
          ),
        ),
        throwsA(isA<MalformedResponseFailure>()),
      );
    },
  );
}
