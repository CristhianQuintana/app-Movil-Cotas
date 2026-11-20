import 'dart:convert';

import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:appcotasiptv/features/session/data/auth_api.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  test('login envía deviceId UUID junto a usuario y contraseña', () async {
    http.Request? loginRequest;
    final store = MemorySessionStore();
    final client = testApiClient(
      client: MockClient((request) async {
        if (request.url.path == ApiPaths.login) {
          loginRequest = request;
          return jsonResponse(authenticatedBody(), 200);
        }
        return jsonResponse(profileBody(), 200);
      }),
      store: store,
    );
    final repository = AuthRepository(
      api: AuthApi(client, now: () => DateTime.utc(2026, 10, 22, 12)),
      store: store,
      deviceIds: const FixedDeviceIdStore('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee'),
      now: () => DateTime.utc(2026, 10, 22, 12),
    );

    await repository.login(username: 'linea.demo', password: 'clave');

    expect(loginRequest, isNotNull);
    final body = jsonDecode(loginRequest!.body) as Map<String, dynamic>;
    expect(body['username'], 'linea.demo');
    expect(body['password'], 'clave');
    expect(body['deviceId'], 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee');
    expect(body['platform'], 'android');
    expect(loginRequest!.headers['content-type'], 'application/json');
  });
}
