import 'package:appcotasiptv/core/logging/safe_logger.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/session/application/session_controller.dart';
import 'package:appcotasiptv/features/session/data/auth_api.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:appcotasiptv/features/session/data/line_session_port.dart';
import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';
import 'support/memory_session_store.dart';

void main() {
  test(
    'restore mantiene la sesión con perfil cacheado si falla la red',
    () async {
      final store = MemorySessionStore();
      await store.write(
        StoredSession(
          accessToken: 'access-token',
          refreshToken: 'refresh-token',
          accessExpiresAt: DateTime.utc(2030, 1, 1),
          tokenType: 'Bearer',
        ),
      );
      await store.writeProfile(
        const UserProfile(
          id: demoCorrelation,
          username: 'linea.demo',
          role: 'CUSTOMER',
          mfaEnabled: false,
        ),
      );

      final client = ApiClient(
        config: testConfig(),
        logger: SafeLogger(enabled: false),
        httpClient: MockClient((_) async {
          throw http.ClientException('Sin conexión.');
        }),
        readAccessToken: () async => (await store.read())?.accessToken,
      );
      final controller = SessionController(
        AuthRepository(
          api: AuthApi(client, now: () => DateTime.utc(2026, 10, 22, 12)),
          store: store,
          deviceIds: const FixedDeviceIdStore('11111111-1111-4111-8111-111111111111'),
          now: () => DateTime.utc(2026, 10, 22, 12),
        ),
      );

      await controller.restore();

      expect(controller.phase, SessionPhase.authenticated);
      expect(controller.profile?.username, 'linea.demo');
      expect(store.values['access'], 'access-token');
      expect(store.values['refresh'], 'refresh-token');
    },
  );

  test('login guarda perfil local junto a los tokens', () async {
    final store = MemorySessionStore();
    final client = ApiClient(
      config: testConfig(),
      logger: SafeLogger(enabled: false),
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/auth/login')) {
          return http.Response(
            '{"type":"authenticated","accessToken":"a","refreshToken":"r",'
            '"expiresIn":120,"tokenType":"Bearer"}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path.endsWith('/auth/me')) {
          return jsonResponse(profileBody(), 200);
        }
        return http.Response('{}', 404);
      }),
      readAccessToken: () async => (await store.read())?.accessToken,
    );
    final repository = AuthRepository(
      api: AuthApi(client, now: () => DateTime.utc(2026, 10, 22, 12)),
      store: store,
      deviceIds: const FixedDeviceIdStore('11111111-1111-4111-8111-111111111111'),
      now: () => DateTime.utc(2026, 10, 22, 12),
    );

    final outcome = await repository.login(
      username: 'linea.demo',
      password: 'clave',
    );

    expect(outcome, isA<LoginSuccess>());
    expect(await store.readProfile(), isNotNull);
    expect((await store.readProfile())!.username, 'linea.demo');
  });

  test('el perfil de la cuenta conserva el correo aunque la línea esté activa', () async {
    final store = MemorySessionStore();
    await store.write(
      StoredSession(
        accessToken: 'account-access',
        refreshToken: 'account-refresh',
        accessExpiresAt: DateTime.utc(2030, 1, 1),
        tokenType: 'Bearer',
      ),
    );
    await store.writeProfile(
      const UserProfile(
        id: demoCorrelation,
        username: 'cliente@correo.com',
        role: 'CUSTOMER',
        mfaEnabled: false,
        email: 'cliente@correo.com',
        photoUrl: 'https://example.com/foto.png',
      ),
    );
    final line = _ActiveLine();
    final client = ApiClient(
      config: testConfig(),
      logger: SafeLogger(enabled: false),
      httpClient: MockClient((request) async {
        final bearer = request.headers['authorization'];
        if (bearer == 'Bearer line-access') {
          return jsonResponse({
            'id': '22222222-2222-4222-8222-222222222222',
            'username': 'linea.demo',
            'role': 'CUSTOMER',
            'mfaEnabled': false,
          }, 200);
        }
        expect(bearer, 'Bearer account-access');
        return jsonResponse({
          'id': demoCorrelation,
          'username': 'cliente@correo.com',
          'role': 'CUSTOMER',
          'mfaEnabled': false,
        }, 200);
      }),
      readAccessToken: () async => line.active ? 'line-access' : 'account-access',
    );
    final repository = AuthRepository(
      api: AuthApi(client, now: () => DateTime.utc(2026, 10, 22, 12)),
      store: store,
      deviceIds: const FixedDeviceIdStore('11111111-1111-4111-8111-111111111111'),
      line: line,
      now: () => DateTime.utc(2026, 10, 22, 12),
    );

    final profile = await repository.currentProfile();

    expect(profile.username, 'cliente@correo.com');
    expect(profile.email, 'cliente@correo.com');
    expect(profile.photoUrl, 'https://example.com/foto.png');
    expect((await store.readProfile())?.email, 'cliente@correo.com');
  });
}

final class _ActiveLine implements LineSessionPort {
  @override
  bool active = true;

  @override
  String? accountUserId = 'cuenta';

  @override
  Future<void> clear() async {}

  @override
  Future<StoredSession?> read() async {
    return StoredSession(
      accessToken: 'line-access',
      refreshToken: 'line-refresh',
      accessExpiresAt: DateTime.utc(2030, 1, 1),
      tokenType: 'Bearer',
    );
  }

  @override
  Future<void> writeSession(StoredSession session) async {}
}
