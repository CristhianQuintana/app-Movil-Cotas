import 'dart:convert';

import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/config/app_config.dart';
import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:appcotasiptv/features/iptv/application/iptv_connection_controller.dart';
import 'package:appcotasiptv/features/iptv/data/iptv_connection_store.dart';
import 'package:appcotasiptv/features/iptv/data/xtream_client.dart';
import 'package:appcotasiptv/features/iptv/data/xtream_parser.dart';
import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';
import 'package:appcotasiptv/features/iptv/domain/xtream_url.dart';
import 'package:appcotasiptv/features/session/data/auth_api.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:appcotasiptv/features/session/domain/account_credentials.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  test('normaliza la URL Xtream sin quitar puerto ni ruta', () {
    final uri = normalizeXtreamServer('http://panel.example:8080/app/player_api.php');
    expect(uri, isNotNull);
    expect(uri!.scheme, 'http');
    expect(uri.host, 'panel.example');
    expect(uri.port, 8080);
    expect(uri.path, '/app');
    expect(normalizeXtreamServer('panel.example'), Uri.parse('http://panel.example'));
    expect(normalizeXtreamServer('ftp://panel.example'), isNull);
    expect(normalizeXtreamServer('http://user:pass@panel.example'), isNull);
  });

  test('auth 1 activa y auth 0 rechaza sin confundir un cuerpo roto', () {
    expect(
      parseXtreamHandshake({
        'user_info': {'auth': 1, 'status': 'Active'},
      }),
      isA<XtreamAccepted>(),
    );
    expect(
      parseXtreamHandshake({
        'user_info': {'auth': '0'},
      }),
      isA<XtreamRejected>(),
    );
    expect(
      parseXtreamHandshake({
        'user_info': {'auth': 1, 'status': 'Expired'},
      }),
      isA<XtreamRejected>(),
    );
    expect(parseXtreamHandshake({'ok': true}), isA<XtreamBadResponse>());
  });

  test('el correo de cuenta no usa la regla de usuario de línea', () {
    expect(
      accountLoginValidationError(email: 'persona@correo.com', password: 'clave'),
      isNull,
    );
    expect(
      accountLoginValidationError(email: 'linea.demo', password: 'clave'),
      isNotNull,
    );
  });

  test('Google no guarda el id token y la línea no pisa la cuenta', () async {
    final account = MemorySessionStore();
    final links = MemoryIptvConnectionStore();
    final line = StoredLineSession(links);
    final requests = <http.Request>[];
    final client = testApiClient(
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path == ApiPaths.google) {
          return jsonResponse(authenticatedBody(accessToken: 'account-access'), 200);
        }
        if (request.url.path == ApiPaths.login) {
          return jsonResponse(
            authenticatedBody(accessToken: 'line-access', refreshToken: 'line-refresh'),
            200,
          );
        }
        if (request.url.path == ApiPaths.me) {
          return jsonResponse(profileBody(), 200);
        }
        return jsonResponse({'code': 'NOT_FOUND'}, 404);
      }),
      store: account,
    );
    final auth = AuthRepository(
      api: AuthApi(client, now: () => DateTime.utc(2026, 11, 17)),
      store: account,
      deviceIds: const FixedDeviceIdStore('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee'),
      line: line,
      now: () => DateTime.utc(2026, 11, 17),
    );
    final iptv = IptvConnectionController(
      auth: auth,
      store: links,
      line: line,
      xtream: XtreamClient(MockClient((_) async => http.Response('{}', 500))),
    );

    final outcome = await auth.loginWithGoogle(idToken: 'google-id-token-value');
    expect(outcome, isA<LoginSuccess>());
    expect(account.values.values.join(' '), isNot(contains('google-id-token-value')));
    final googleBody = jsonDecode(requests.first.body) as Map<String, dynamic>;
    expect(googleBody['platform'], 'android');
    expect(googleBody.containsKey('idToken'), isTrue);

    line.accountUserId = '11111111-1111-4111-8111-111111111111';
    final connected = await iptv.connectCotas(username: 'linea.demo', password: 'clave');
    expect(connected, isTrue);
    final lineLogin = requests.where((request) => request.url.path == ApiPaths.login);
    expect(lineLogin.single.url.origin, AppConfig.cotasLineLoginOrigin.origin);
    expect(requests.first.url.host, isNot(AppConfig.internalTestHost));
    expect(account.values['access'], 'account-access');
    expect(links.values.values.single.accessToken, 'line-access');
    expect(links.values.values.single.toString(), isNot(contains('line-access')));

    final other = await links.read('otra-cuenta');
    expect(other, isNull);
  });

  test('un panel caído no borra las credenciales Xtream', () async {
    final account = MemorySessionStore();
    final links = MemoryIptvConnectionStore();
    final line = StoredLineSession(links);
    line.accountUserId = 'cuenta-1';
    final saved = StoredIptvLink(
      accountUserId: 'cuenta-1',
      mode: IptvServiceMode.xtream,
      serverUrl: 'http://panel.example:8080',
      username: 'viewer',
      password: 'panel-secret',
    );
    await links.write(saved);
    final auth = AuthRepository(
      api: AuthApi(
        testApiClient(
          client: MockClient((_) async => http.Response('{}', 500)),
          store: account,
        ),
        now: () => DateTime.utc(2026, 11, 17),
      ),
      store: account,
      deviceIds: const FixedDeviceIdStore('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee'),
      line: line,
      now: () => DateTime.utc(2026, 11, 17),
    );
    var calls = 0;
    final iptv = IptvConnectionController(
      auth: auth,
      store: links,
      line: line,
      xtream: XtreamClient(
        MockClient((request) async {
          calls += 1;
          expect(request.url.query, isNot(contains('Bearer')));
          throw http.ClientException('caida');
        }),
      ),
    );

    await iptv.restore('cuenta-1');

    expect(iptv.phase, IptvLinkPhase.unavailable);
    expect(iptv.isXtreamReady, isFalse);
    expect((await links.read('cuenta-1'))?.password, 'panel-secret');
    expect(calls, greaterThan(0));
  });

  test('credenciales Xtream inválidas no marcan conectado ni se borran', () async {
    final account = MemorySessionStore();
    final links = MemoryIptvConnectionStore();
    final line = StoredLineSession(links);
    line.accountUserId = 'cuenta-1';
    await links.write(
      const StoredIptvLink(
        accountUserId: 'cuenta-1',
        mode: IptvServiceMode.xtream,
        serverUrl: 'http://panel.example',
        username: 'viewer',
        password: 'panel-secret',
      ),
    );
    final iptv = IptvConnectionController(
      auth: AuthRepository(
        api: AuthApi(
          testApiClient(
            client: MockClient((_) async => http.Response('{}', 200)),
            store: account,
          ),
          now: () => DateTime.utc(2026, 11, 17),
        ),
        store: account,
        deviceIds: const FixedDeviceIdStore('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee'),
        line: line,
        now: () => DateTime.utc(2026, 11, 17),
      ),
      store: links,
      line: line,
      xtream: XtreamClient(
        MockClient(
          (_) async => http.Response(
            jsonEncode({
              'user_info': {'auth': 0},
            }),
            200,
          ),
        ),
      ),
    );

    await iptv.restore('cuenta-1');

    expect(iptv.phase, IptvLinkPhase.invalidCredentials);
    expect(iptv.isXtreamReady, isFalse);
    expect((await links.read('cuenta-1'))?.password, 'panel-secret');
  });

  test('un rechazo de red en ACCESO COTAS no se muestra en STREAM CODE', () async {
    final account = MemorySessionStore();
    final links = MemoryIptvConnectionStore();
    final line = StoredLineSession(links);
    line.accountUserId = 'cuenta-1';
    final iptv = IptvConnectionController(
      auth: AuthRepository(
        api: AuthApi(
          testApiClient(
            client: MockClient((request) async {
              expect(request.url.origin, AppConfig.cotasLineLoginOrigin.origin);
              return jsonResponse({
                'statusCode': 403,
                'code': 'LOGIN_NETWORK_RESTRICTED',
                'message': 'restricted',
              }, 403);
            }),
            store: account,
          ),
          now: () => DateTime.utc(2026, 11, 17),
        ),
        store: account,
        deviceIds: const FixedDeviceIdStore('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee'),
        line: line,
        now: () => DateTime.utc(2026, 11, 17),
      ),
      store: links,
      line: line,
      xtream: XtreamClient(MockClient((_) async => http.Response('{}', 500))),
    );

    final connected = await iptv.connectCotas(username: 'linea.demo', password: 'clave');

    expect(connected, isFalse);
    expect(iptv.phase, IptvLinkPhase.invalidCredentials);
    expect(iptv.message, 'Credenciales incorrectas.');
    expect(iptv.failureMode, IptvServiceMode.cotas);

    iptv.dismissFailure(IptvServiceMode.xtream);

    expect(iptv.message, isNull);
    expect(iptv.failureMode, isNull);
    expect(iptv.phase, IptvLinkPhase.notConnected);
  });

  test('la línea demo entra por la API pública y una línea real no', () async {
    final account = MemorySessionStore();
    final links = MemoryIptvConnectionStore();
    final line = StoredLineSession(links);
    line.accountUserId = 'cuenta-1';
    final requests = <http.Request>[];
    final iptv = IptvConnectionController(
      auth: AuthRepository(
        api: AuthApi(
          testApiClient(
            client: MockClient((request) async {
              requests.add(request);
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              if (body['username'] == AppConfig.demoLineUsername &&
                  body['password'] != AppConfig.demoLineUsername) {
                return jsonResponse({
                  'statusCode': 401,
                  'code': 'INVALID_CREDENTIALS',
                  'message': 'rejected',
                }, 401);
              }
              return jsonResponse(
                authenticatedBody(
                  accessToken: 'demo-access',
                  refreshToken: 'demo-refresh',
                ),
                200,
              );
            }),
            store: account,
          ),
          now: () => DateTime.utc(2026, 11, 24),
        ),
        store: account,
        deviceIds: const FixedDeviceIdStore('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee'),
        line: line,
        now: () => DateTime.utc(2026, 11, 24),
      ),
      store: links,
      line: line,
      xtream: XtreamClient(MockClient((_) async => http.Response('{}', 500))),
    );

    final rejected = await iptv.connectCotas(
      username: 'demo123',
      password: 'otra',
    );
    expect(rejected, isFalse);
    expect(iptv.phase, IptvLinkPhase.invalidCredentials);
    expect(requests.single.url.origin, AppConfig.demoLineLoginOrigin.origin);
    expect(requests.single.url.origin, isNot(AppConfig.cotasLineLoginOrigin.origin));

    final connected = await iptv.connectCotas(
      username: ' demo123 ',
      password: 'demo123',
    );
    expect(connected, isTrue);
    expect(iptv.isDemoLine, isTrue);
    expect(requests.last.url.origin, AppConfig.demoLineLoginOrigin.origin);
    expect(requests.last.url.path, ApiPaths.login);

    requests.clear();
    await iptv.disconnect();
    line.accountUserId = 'cuenta-1';
    final corporate = await iptv.connectCotas(
      username: 'linea.real',
      password: 'clave',
    );
    expect(corporate, isTrue);
    expect(iptv.isDemoLine, isFalse);
    expect(requests.single.url.origin, AppConfig.cotasLineLoginOrigin.origin);
  });
}
