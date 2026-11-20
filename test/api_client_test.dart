import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/logging/safe_logger.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  test('no sigue redirecciones ni pone el token en la URL', () async {
    final seen = <http.Request>[];
    final client = ApiClient(
      config: testConfig(),
      logger: SafeLogger(enabled: false),
      readAccessToken: () async => 'access-secret',
      httpClient: MockClient((request) async {
        seen.add(request);
        return http.Response(
          '',
          302,
          headers: {'location': 'http://evil.example'},
        );
      }),
    );

    await expectLater(
      client.send(method: 'GET', path: ApiPaths.me, authenticated: true),
      throwsA(isA<RedirectFailure>()),
    );
    final request = seen.single;
    expect(request.followRedirects, isFalse);
    expect(request.url.query, isEmpty);
    expect(request.url.toString(), isNot(contains('access-secret')));
    expect(request.headers['authorization'], 'Bearer access-secret');
    expect(request.headers['x-correlation-id'], isNotEmpty);
  });

  test('un GET de red se reintenta una vez y un POST no', () async {
    var gets = 0;
    final getClient = ApiClient(
      config: testConfig(),
      logger: SafeLogger(enabled: false),
      retryDelay: Duration.zero,
      httpClient: MockClient((request) async {
        gets += 1;
        if (gets == 1) {
          throw http.ClientException('caida');
        }
        return jsonResponse({'status': 'ok'}, 200);
      }),
    );
    final response = await getClient.send(
      method: 'GET',
      path: ApiPaths.live,
      allowRetry: true,
    );
    expect(response.statusCode, 200);
    expect(gets, 2);

    var posts = 0;
    final postClient = ApiClient(
      config: testConfig(),
      logger: SafeLogger(enabled: false),
      retryDelay: Duration.zero,
      httpClient: MockClient((request) async {
        posts += 1;
        throw http.ClientException('caida');
      }),
    );
    await expectLater(
      postClient.send(
        method: 'POST',
        path: ApiPaths.login,
        jsonBody: {'username': 'linea.demo', 'password': 'clave'},
        allowRetry: true,
      ),
      throwsA(isA<NetworkFailure>()),
    );
    expect(posts, 1);
  });

  test('un cuerpo demasiado grande o malformado no se acepta', () async {
    final oversized = ApiClient(
      config: testConfig(),
      logger: SafeLogger(enabled: false),
      maxResponseBytes: 16,
      httpClient: MockClient(
        (request) async =>
            http.Response('{"status":"ok","extra":"0123456789"}', 200),
      ),
    );
    await expectLater(
      oversized.send(method: 'GET', path: ApiPaths.live),
      throwsA(isA<PayloadTooLargeFailure>()),
    );

    final malformed = ApiClient(
      config: testConfig(),
      logger: SafeLogger(enabled: false),
      httpClient: MockClient((request) async => http.Response('{', 200)),
    );
    await expectLater(
      malformed.send(method: 'GET', path: ApiPaths.live),
      throwsA(isA<MalformedResponseFailure>()),
    );
  });

  test('un fallo TLS no se convierte en HTTP', () async {
    final client = ApiClient(
      config: testConfig(),
      logger: SafeLogger(enabled: false),
      httpClient: MockClient((request) async {
        throw http.ClientException(
          'HandshakeException: certificate verify failed',
        );
      }),
    );

    await expectLater(
      client.send(method: 'GET', path: ApiPaths.live),
      throwsA(isA<TlsFailure>()),
    );
  });

  test('rechaza credenciales en la consulta', () async {
    final client = ApiClient(
      config: testConfig(),
      logger: SafeLogger(enabled: false),
      httpClient: MockClient(
        (request) async => jsonResponse({'status': 'ok'}, 200),
      ),
    );

    await expectLater(
      client.send(
        method: 'GET',
        path: ApiPaths.live,
        query: {'token': 'secret'},
      ),
      throwsArgumentError,
    );
  });

  test('connectTimeout por request evita cortar EPG lento a 8s', () async {
    final client = ApiClient(
      config: testConfig(),
      logger: SafeLogger(enabled: false),
      httpClient: MockClient((request) async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        return jsonResponse({
          'items': [
            {
              'title': 'Noticias',
              'streamId': 1,
              'channelName': 'Canal',
              'programId': 'p1',
            },
          ],
        }, 200);
      }),
    );

    final response = await client.send(
      method: 'GET',
      path: ApiPaths.liveEpgSearch,
      query: {'q': 'noti'},
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 60),
    );
    expect(response.statusCode, 200);
  });
}
