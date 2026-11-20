import 'dart:convert';

import 'package:appcotasiptv/app/cotas_app.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/config/google_oauth.dart';
import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/session/application/google_identity_client.dart';
import 'package:appcotasiptv/features/session/application/session_controller.dart';
import 'package:appcotasiptv/features/session/data/auth_api.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';
import 'support/sync_client.dart';

void main() {
  test('la compilación usa el cliente web como serverClientId', () {
    final config = testConfig();
    expect(config.googleServerClientId, CotasGoogleOAuth.webClientId);
    expect(config.googleServerClientId, isNot(CotasGoogleOAuth.androidClientId));
  });

  test('un ID token por vencer se pide de nuevo y uno vigente no', () {
    final soon = DateTime.now().toUtc().add(const Duration(seconds: 30));
    final later = DateTime.now().toUtc().add(const Duration(hours: 1));
    expect(
      googleIdTokenNeedsRefresh(_idToken(soon), DateTime.now()),
      isTrue,
    );
    expect(
      googleIdTokenNeedsRefresh(_idToken(later), DateTime.now()),
      isFalse,
    );
    expect(googleIdTokenNeedsRefresh('no-es-jwt', DateTime.now()), isTrue);
  });

  test('Google entrega sesión COTAS y el ID token no viaja como Bearer', () async {
    final googleToken = _idToken(DateTime.utc(2030));
    final flow = _flow((request) async {
      if (request.url.path == ApiPaths.google) {
        return jsonResponse(
          authenticatedBody(accessToken: 'cotas-access', refreshToken: 'cotas-refresh'),
          200,
        );
      }
      if (request.url.path == ApiPaths.me) {
        return jsonResponse(profileBody(), 200);
      }
      return jsonResponse({'code': 'NOT_FOUND'}, 404);
    });

    await flow.session.loginWithGoogleIdToken(googleToken);

    expect(flow.session.phase, SessionPhase.authenticated);
    expect(flow.store.values['access'], 'cotas-access');
    expect(flow.store.values['refresh'], 'cotas-refresh');
    expect(flow.store.values.values.join(' '), isNot(contains(googleToken)));
    final google = flow.requests.singleWhere(
      (request) => request.url.path == ApiPaths.google,
    );
    final body = jsonDecode(google.body) as Map<String, dynamic>;
    expect(body['idToken'], googleToken);
    expect(body['platform'], 'android');
    expect(body['deviceId'], 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee');
    expect(google.headers['authorization'], isNull);
    final me = flow.requests.singleWhere((request) => request.url.path == ApiPaths.me);
    expect(me.headers['Authorization'], 'Bearer cotas-access');
    expect(me.headers['Authorization'], isNot(contains(googleToken)));
  });

  test('ACCOUNT_LINK_REQUIRED abre la vinculación sin crear sesión', () async {
    final flow = _flow((request) async {
      return jsonResponse({'code': 'ACCOUNT_LINK_REQUIRED'}, 409);
    });

    await flow.session.loginWithGoogleIdToken(_idToken(DateTime.utc(2030)));

    expect(flow.session.googleLinkRequired, isTrue);
    expect(flow.session.phase, isNot(SessionPhase.authenticated));
    expect(flow.store.values, isEmpty);
    expect(flow.session.message, messageForApiCode('ACCOUNT_LINK_REQUIRED'));
  });

  test('la vinculación correcta guarda la sesión COTAS', () async {
    final token = _idToken(DateTime.utc(2030));
    final flow = _flow((request) async {
      if (request.url.path == ApiPaths.google) {
        return jsonResponse({'code': 'ACCOUNT_LINK_REQUIRED'}, 409);
      }
      if (request.url.path == ApiPaths.googleLink) {
        return jsonResponse(authenticatedBody(accessToken: 'linked-access'), 200);
      }
      if (request.url.path == ApiPaths.me) {
        return jsonResponse(profileBody(), 200);
      }
      return jsonResponse({'code': 'NOT_FOUND'}, 404);
    });

    await flow.session.loginWithGoogleIdToken(token);
    await flow.session.linkGoogleAccount('clave-cotas');

    expect(flow.session.phase, SessionPhase.authenticated);
    expect(flow.session.googleLinkRequired, isFalse);
    expect(flow.store.values['access'], 'linked-access');
    final link = flow.requests.singleWhere(
      (request) => request.url.path == ApiPaths.googleLink,
    );
    final body = jsonDecode(link.body) as Map<String, dynamic>;
    expect(body['idToken'], token);
    expect(body['password'], 'clave-cotas');
    expect(body['platform'], 'android');
    expect(link.headers['authorization'], isNull);
    expect(flow.store.values.values.join(' '), isNot(contains(token)));
  });

  test('una contraseña incorrecta no vincula ni borra el intento', () async {
    final flow = _flow((request) async {
      if (request.url.path == ApiPaths.google) {
        return jsonResponse({'code': 'ACCOUNT_LINK_REQUIRED'}, 409);
      }
      return jsonResponse({'code': 'INVALID_CREDENTIALS'}, 401);
    });

    await flow.session.loginWithGoogleIdToken(_idToken(DateTime.utc(2030)));
    await flow.session.linkGoogleAccount('clave-mal');

    expect(flow.session.phase, SessionPhase.failure);
    expect(flow.session.googleLinkRequired, isTrue);
    expect(flow.session.message, messageForApiCode('INVALID_CREDENTIALS'));
    expect(flow.store.values, isEmpty);
  });

  test('IDENTITY_CONFLICT no cambia de cuenta', () async {
    final flow = _flow((request) async {
      return jsonResponse({'code': 'IDENTITY_CONFLICT'}, 409);
    });

    await flow.session.loginWithGoogleIdToken(_idToken(DateTime.utc(2030)));

    expect(flow.session.phase, SessionPhase.failure);
    expect(flow.session.googleLinkRequired, isFalse);
    expect(flow.session.message, messageForApiCode('IDENTITY_CONFLICT'));
    expect(flow.store.values, isEmpty);
  });

  test('un token vencido se renueva antes de vincular', () async {
    final expired = _idToken(DateTime.now().toUtc().subtract(const Duration(minutes: 5)));
    final fresh = _idToken(DateTime.utc(2030));
    final flow = _flow((request) async {
      if (request.url.path == ApiPaths.google) {
        return jsonResponse({'code': 'ACCOUNT_LINK_REQUIRED'}, 409);
      }
      if (request.url.path == ApiPaths.googleLink) {
        return jsonResponse(authenticatedBody(accessToken: 'linked-access'), 200);
      }
      if (request.url.path == ApiPaths.me) {
        return jsonResponse(profileBody(), 200);
      }
      return jsonResponse({'code': 'NOT_FOUND'}, 404);
    });

    await flow.session.loginWithGoogleIdToken(expired);
    await flow.session.linkGoogleAccount('clave-cotas', refreshIdToken: () async => fresh);

    final link = flow.requests.singleWhere(
      (request) => request.url.path == ApiPaths.googleLink,
    );
    final body = jsonDecode(link.body) as Map<String, dynamic>;
    expect(body['idToken'], fresh);
    expect(body['idToken'], isNot(expired));
    expect(flow.session.phase, SessionPhase.authenticated);
  });

  test('GOOGLE_TOKEN_INVALID reintenta la vinculación con un token nuevo', () async {
    final first = _idToken(DateTime.utc(2030));
    final second = _idToken(DateTime.utc(2031));
    var links = 0;
    final flow = _flow((request) async {
      if (request.url.path == ApiPaths.google) {
        return jsonResponse({'code': 'ACCOUNT_LINK_REQUIRED'}, 409);
      }
      if (request.url.path == ApiPaths.googleLink) {
        links += 1;
        if (links == 1) {
          return jsonResponse({'code': 'GOOGLE_TOKEN_INVALID'}, 401);
        }
        return jsonResponse(authenticatedBody(accessToken: 'linked-access'), 200);
      }
      if (request.url.path == ApiPaths.me) {
        return jsonResponse(profileBody(), 200);
      }
      return jsonResponse({'code': 'NOT_FOUND'}, 404);
    });

    await flow.session.loginWithGoogleIdToken(first);
    await flow.session.linkGoogleAccount('clave-cotas', refreshIdToken: () async => second);

    expect(links, 2);
    expect(flow.session.phase, SessionPhase.authenticated);
    final bodies = flow.requests
        .where((request) => request.url.path == ApiPaths.googleLink)
        .map((request) => jsonDecode(request.body) as Map<String, dynamic>)
        .toList();
    expect(bodies.first['idToken'], first);
    expect(bodies.last['idToken'], second);
  });

  test('cancelar la renovación del token no crea sesión', () async {
    final flow = _flow((request) async {
      if (request.url.path == ApiPaths.google) {
        return jsonResponse({'code': 'ACCOUNT_LINK_REQUIRED'}, 409);
      }
      return jsonResponse({'code': 'GOOGLE_TOKEN_INVALID'}, 401);
    });

    await flow.session.loginWithGoogleIdToken(_idToken(DateTime.utc(2030)));
    await flow.session.linkGoogleAccount('clave-cotas', refreshIdToken: () async => null);

    expect(flow.session.phase, isNot(SessionPhase.authenticated));
    expect(flow.store.values, isEmpty);
    expect(
      flow.requests.where((request) => request.url.path == ApiPaths.googleLink),
      hasLength(1),
    );
  });

  test('cerrar sesión borra los tokens y el reinicio recupera una sesión vigente', () async {
    final flow = _flow((request) async {
      if (request.url.path == ApiPaths.google) {
        return jsonResponse(authenticatedBody(), 200);
      }
      if (request.url.path == ApiPaths.me) {
        return jsonResponse(profileBody(), 200);
      }
      if (request.url.path == ApiPaths.logout) {
        return http.Response('', 204);
      }
      return jsonResponse({'code': 'NOT_FOUND'}, 404);
    });

    await flow.session.loginWithGoogleIdToken(_idToken(DateTime.utc(2030)));
    expect(flow.store.values['access'], 'access-token');

    final restored = SessionController(flow.auth);
    await restored.restore();
    await Future<void>.delayed(Duration.zero);
    expect(restored.phase, SessionPhase.authenticated);
    expect(restored.profile?.username, 'linea.demo');

    await restored.logout();
    expect(flow.store.values.containsKey('access'), isFalse);
    expect(flow.store.values.containsKey('refresh'), isFalse);
    expect(flow.store.values.containsKey('profile'), isFalse);
    expect(restored.phase, SessionPhase.anonymous);
  });

  test('la sesión vencida se renueva con el refresh COTAS', () async {
    final store = MemorySessionStore();
    await store.write(
      StoredSession(
        accessToken: 'viejo-access',
        refreshToken: 'cotas-refresh',
        accessExpiresAt: DateTime.utc(2020),
        tokenType: 'Bearer',
      ),
    );
    final requests = <http.Request>[];
    final client = testApiClient(
      store: store,
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path == ApiPaths.refresh) {
          return jsonResponse(
            authenticatedBody(accessToken: 'nuevo-access', refreshToken: 'nuevo-refresh'),
            200,
          );
        }
        return jsonResponse({'code': 'NOT_FOUND'}, 404);
      }),
    );
    final auth = AuthRepository(
      api: AuthApi(client, now: () => DateTime.utc(2026, 11, 17)),
      store: store,
      deviceIds: const FixedDeviceIdStore('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee'),
      now: () => DateTime.utc(2026, 11, 17),
    );

    expect(await auth.currentAccessToken(), 'nuevo-access');
    final refresh = requests.single;
    expect(refresh.url.path, ApiPaths.refresh);
    expect(jsonDecode(refresh.body), {'refreshToken': 'cotas-refresh'});
    expect(refresh.headers.values.join(' '), isNot(contains('idToken')));
  });

  test('un fallo de red al canjear Google no guarda sesión', () async {
    final flow = _flow((request) async {
      throw http.ClientException('Sin conexión.');
    });

    await flow.session.loginWithGoogleIdToken(_idToken(DateTime.utc(2030)));

    expect(flow.session.phase, SessionPhase.failure);
    expect(flow.store.values, isEmpty);
  });

  testWidgets('cancelar el selector no crea sesión', (tester) async {
    final store = MemorySessionStore();
    final google = _ScriptedGoogle([null]);
    final dependencies = testDependencies(
      store: store,
      googleIdentity: google,
      client: SyncClient((request) {
        fail('No debe llamarse al backend si se cancela Google.');
      }),
    );
    await tester.pumpWidget(
      CotasApp(dependencies: dependencies, showOnboardingIntro: false),
    );
    await _until(tester, find.byKey(const Key('cotas-login-email')));
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cotas-login-google')).last);
    await tester.pump();

    expect(google.calls, 1);
    expect(find.byKey(const Key('cotas-account-login')), findsOneWidget);
    expect(store.values, isEmpty);
    expect(dependencies.sessionController.phase, isNot(SessionPhase.authenticated));
  });

  testWidgets('vincular desde la pantalla deja al usuario en el home vacío', (tester) async {
    final token = _idToken(DateTime.utc(2030));
    final google = _ScriptedGoogle([token]);
    final requests = <http.Request>[];
    final dependencies = testDependencies(
      googleIdentity: google,
      client: SyncClient((request) {
        requests.add(request);
        if (request.url.path == ApiPaths.google) {
          return jsonResponse({'code': 'ACCOUNT_LINK_REQUIRED'}, 409);
        }
        if (request.url.path == ApiPaths.googleLink) {
          return jsonResponse(authenticatedBody(accessToken: 'linked-access'), 200);
        }
        if (request.url.path == ApiPaths.me) {
          return jsonResponse(profileBody(), 200);
        }
        return jsonResponse({'code': 'NOT_FOUND'}, 404);
      }),
    );
    await tester.pumpWidget(
      CotasApp(dependencies: dependencies, showOnboardingIntro: false),
    );
    await _until(tester, find.byKey(const Key('cotas-login-email')));
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cotas-login-google')).last);
    await _until(tester, find.byKey(const Key('cotas-link-password')));
    expect(find.text('detalle interno'), findsNothing);

    await tester.enterText(find.byKey(const Key('cotas-link-password')), 'clave-cotas');
    await tester.tap(find.byKey(const Key('cotas-login-submit')));
    await _until(tester, find.byKey(const Key('iptv-method-xtream')));

    expect(find.byKey(const Key('iptv-method-page')), findsOneWidget);
    expect(dependencies.sessionController.phase, SessionPhase.authenticated);
  });
}

String _idToken(DateTime expiry) {
  String encode(Object value) {
    return base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  }

  final seconds = expiry.toUtc().millisecondsSinceEpoch ~/ 1000;
  return '${encode({'alg': 'none'})}.${encode({'exp': seconds})}.sig';
}

final class _ScriptedGoogle implements GoogleIdentityClient {
  _ScriptedGoogle(this._tokens);

  final List<String?> _tokens;
  var calls = 0;

  @override
  bool get isConfigured => true;

  @override
  Future<String?> requestIdToken() async => _tokens[calls++];

  @override
  Future<void> signOut() async {}

  @override
  String? get accountEmail => null;

  @override
  String? get accountPhotoUrl => null;
}

typedef _Flow = ({
  SessionController session,
  AuthRepository auth,
  MemorySessionStore store,
  List<http.Request> requests,
});

_Flow _flow(Future<http.Response> Function(http.Request request) handler) {
  final store = MemorySessionStore();
  final requests = <http.Request>[];
  final client = testApiClient(
    store: store,
    client: MockClient((request) async {
      requests.add(request);
      return handler(request);
    }),
  );
  final auth = AuthRepository(
    api: AuthApi(client, now: () => DateTime.utc(2026, 11, 17)),
    store: store,
    deviceIds: const FixedDeviceIdStore('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee'),
    now: () => DateTime.utc(2026, 11, 17),
  );
  return (
    session: SessionController(auth),
    auth: auth,
    store: store,
    requests: requests,
  );
}

Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 60; attempt++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('No apareció $finder');
}
