import 'dart:async';

import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/logging/safe_logger.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/connection/data/health_api.dart';
import 'package:appcotasiptv/features/connection/domain/backend_connection.dart';
import 'package:appcotasiptv/features/session/data/auth_api.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 10, 22, 12);

  test('ready distingue API viva y base de datos caída', () async {
    final health = HealthApi(
      _client((request) async {
        if (request.url.path == ApiPaths.live) {
          return jsonResponse({'status': 'ok'}, 200);
        }
        return jsonResponse(
          {
            'statusCode': 503,
            'code': 'DEPENDENCY_UNAVAILABLE',
            'message': 'La base de datos no está disponible.',
            'correlationId': demoCorrelation,
          },
          503,
          headers: {'x-correlation-id': demoCorrelation},
        );
      }),
    );

    final status = await health.check();

    expect(status.phase, ConnectionPhase.databaseDown);
    expect(status.correlationId, demoCorrelation);
  });

  test(
    'login válido guarda la sesión, no la contraseña, y lee el perfil',
    () async {
      final store = MemorySessionStore();
      final logs = <String>[];
      final repository = _repository(
        store: store,
        logger: SafeLogger(enabled: true, sink: logs.add),
        handler: (request) async {
          if (request.url.path == ApiPaths.login) {
            expect(request.url.query, isEmpty);
            expect(request.body, contains('linea.demo'));
            expect(request.body, contains('deviceId'));
            expect(request.body, contains('11111111-1111-4111-8111-111111111111'));
            return jsonResponse(authenticatedBody(), 200);
          }
          expect(request.headers['authorization'], 'Bearer access-token');
          return jsonResponse(profileBody(), 200);
        },
      );

      final outcome = await repository.login(
        username: 'linea.demo',
        password: 'clave-secreta',
      );

      expect(outcome, isA<LoginSuccess>());
      expect((outcome as LoginSuccess).profile.username, 'linea.demo');
      expect(store.values.values.join(' '), isNot(contains('clave-secreta')));
      expect(logs.join('\n'), isNot(contains('clave-secreta')));
      expect(logs.join('\n'), isNot(contains('access-token')));
    },
  );

  test('el enrolamiento MFA no deja token en el dispositivo', () async {
    final store = MemorySessionStore();
    final repository = _repository(
      store: store,
      handler: (request) async {
        return jsonResponse({
          'type': 'mfa_enrollment_required',
          'enrollmentToken': 'enrollment-secret',
          'expiresIn': 600,
        }, 200);
      },
    );

    final outcome = await repository.login(
      username: 'operador',
      password: 'clave-secreta',
    );

    expect(outcome, isA<LoginRejected>());
    expect(store.values, isEmpty);
  });

  test(
    'el cierre de sesión limpia el almacén aunque el backend falle',
    () async {
      final store = MemorySessionStore();
      await store.write(
        StoredSession(
          accessToken: 'access-token',
          refreshToken: 'refresh-token',
          accessExpiresAt: now.add(const Duration(minutes: 5)),
          tokenType: 'Bearer',
        ),
      );
      final repository = _repository(
        store: store,
        handler: (request) async => jsonResponse({
          'statusCode': 500,
          'code': 'INTERNAL_ERROR',
          'message': 'x',
        }, 500),
      );

      await repository.logout();

      expect(store.values, isEmpty);
    },
  );

  test(
    'una sesión vencida se renueva una sola vez aunque haya dos lecturas',
    () async {
      final store = MemorySessionStore();
      await store.write(
        StoredSession(
          accessToken: 'old-access',
          refreshToken: 'old-refresh',
          accessExpiresAt: DateTime.utc(2020),
          tokenType: 'Bearer',
        ),
      );
      final started = Completer<void>();
      final gate = Completer<void>();
      var refreshCalls = 0;
      final repository = _repository(
        store: store,
        handler: (request) async {
          if (request.url.path == ApiPaths.refresh) {
            refreshCalls += 1;
            expect(request.url.toString(), isNot(contains('old-refresh')));
            if (!started.isCompleted) {
              started.complete();
            }
            await gate.future;
            return jsonResponse(
              authenticatedBody(
                accessToken: 'new-access',
                refreshToken: 'new-refresh',
              ),
              200,
            );
          }
          expect(request.headers['authorization'], 'Bearer new-access');
          return jsonResponse(profileBody(), 200);
        },
      );

      final first = repository.currentProfile();
      await started.future;
      final second = repository.currentProfile();
      gate.complete();
      final profiles = await Future.wait([first, second]);

      expect(refreshCalls, 1);
      expect(profiles.every((profile) => profile.role == 'CUSTOMER'), isTrue);
      expect(store.values['refresh'], 'new-refresh');
      expect(store.values['access'], isNot(contains('old-refresh')));
    },
  );

  test('si la renovación falla se borra la sesión local', () async {
    final store = MemorySessionStore();
    await store.write(
      StoredSession(
        accessToken: 'old-access',
        refreshToken: 'old-refresh',
        accessExpiresAt: DateTime.utc(2020),
        tokenType: 'Bearer',
      ),
    );
    final repository = _repository(
      store: store,
      handler: (request) async => jsonResponse({
        'statusCode': 401,
        'code': 'UNAUTHORIZED',
        'message': 'Autenticación requerida.',
      }, 401),
    );

    await expectLater(repository.currentProfile(), throwsA(isA<ApiFailure>()));
    expect(store.values, isEmpty);
  });
}

ApiClient _client(
  Future<http.Response> Function(http.Request request) handler,
) {
  return ApiClient(
    config: testConfig(),
    logger: SafeLogger(enabled: false),
    httpClient: MockClient(handler),
    readAccessToken: () async => null,
  );
}

AuthRepository _repository({
  required MemorySessionStore store,
  required Future<http.Response> Function(http.Request request) handler,
  SafeLogger? logger,
}) {
  final client = ApiClient(
    config: testConfig(),
    logger: logger ?? SafeLogger(enabled: false),
    httpClient: MockClient(handler),
    readAccessToken: () async => (await store.read())?.accessToken,
  );
  return AuthRepository(
    api: AuthApi(client, now: () => DateTime.utc(2026, 10, 22, 12)),
    store: store,
    deviceIds: const FixedDeviceIdStore('11111111-1111-4111-8111-111111111111'),
    now: () => DateTime.utc(2026, 10, 22, 12),
  );
}
