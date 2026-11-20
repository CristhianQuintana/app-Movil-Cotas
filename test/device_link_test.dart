import 'dart:convert';

import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/account/data/account_api.dart';
import 'package:appcotasiptv/features/account/domain/linked_device.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';

Future<MemorySessionStore> _authedStore() async {
  final store = MemorySessionStore();
  await store.write(
    StoredSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      accessExpiresAt: DateTime.utc(2026, 12, 1),
      tokenType: 'Bearer',
    ),
  );
  return store;
}

void main() {
  group('DeviceLinkCode.parse', () {
    test('lee payload canónico cotas://device-link', () {
      expect(
        DeviceLinkCode.parse('cotas://device-link?code=AB3K7N2P'),
        'AB3K7N2P',
      );
    });

    test('normaliza a mayúsculas y rechaza ambiguos', () {
      expect(DeviceLinkCode.parse('ab3k7n2p'), 'AB3K7N2P');
      expect(DeviceLinkCode.parse('AB3K7N2O'), isNull); // O inválida
      expect(DeviceLinkCode.parse('ABC'), isNull);
    });

    test('acepta código suelto o query embebida', () {
      expect(DeviceLinkCode.parse('  AB3K7N2P  '), 'AB3K7N2P');
      expect(
        DeviceLinkCode.parse('https://cotas.app/link?code=AB3K7N2P'),
        'AB3K7N2P',
      );
    });
  });

  group('LinkedDevicesPage / DeviceLinkApproval', () {
    test('parsea listado GET /devices', () {
      final page = LinkedDevicesPage.fromJson({
        'used': 2,
        'limit': 3,
        'items': [
          {
            'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
            'platform': 'ANDROID',
            'deviceName': 'Mi celular',
            'status': 'ACTIVE',
            'current': true,
            'createdAt': '2026-11-01T10:00:00.000Z',
            'lastSeenAt': '2026-11-05T17:55:00.000Z',
          },
          {
            'id': 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
            'platform': 'TV',
            'deviceName': 'cuarto02',
            'status': 'ACTIVE',
            'current': false,
            'createdAt': '2026-11-05T18:00:00.000Z',
            'lastSeenAt': '2026-11-05T18:00:00.000Z',
          },
        ],
      });
      expect(page.used, 2);
      expect(page.limit, 3);
      expect(page.items, hasLength(2));
      expect(page.items.first.current, isTrue);
      expect(page.items.last.platformLabel, 'Televisor');
      expect(page.items.last.deviceName, 'cuarto02');
    });

    test('parsea approve', () {
      final approval = DeviceLinkApproval.fromJson({
        'status': 'approved',
        'used': 2,
        'limit': 3,
        'device': {
          'id': 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
          'deviceName': 'cuarto02',
          'platform': 'TV',
          'createdAt': '2026-11-05T18:00:00.000Z',
        },
      });
      expect(approval.status, 'approved');
      expect(approval.used, 2);
      expect(approval.limit, 3);
      expect(approval.device.deviceName, 'cuarto02');
      expect(approval.device.platform, 'TV');
    });
  });

  group('AccountApi device-link', () {
    test('approve envía linkCode y deviceName', () async {
      http.Request? seen;
      final store = await _authedStore();
      final api = AccountApi(
        testApiClient(
          client: MockClient((request) async {
            seen = request;
            return jsonResponse({
              'status': 'approved',
              'used': 2,
              'limit': 3,
              'device': {
                'id': 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
                'deviceName': 'cuarto02',
                'platform': 'TV',
                'createdAt': '2026-11-05T18:00:00.000Z',
              },
            }, 200);
          }),
          store: store,
        ),
      );

      final result = await api.approveDeviceLink(
        linkCode: 'ab3k7n2p',
        deviceName: ' cuarto02 ',
      );

      expect(seen!.method, 'POST');
      expect(seen!.url.path, ApiPaths.deviceLinkApprove);
      final body = jsonDecode(seen!.body) as Map<String, dynamic>;
      expect(body['linkCode'], 'AB3K7N2P');
      expect(body['deviceName'], 'cuarto02');
      expect(result.device.deviceName, 'cuarto02');
    });

    test('revoke llama DELETE /devices/{id}', () async {
      http.Request? seen;
      final store = await _authedStore();
      final api = AccountApi(
        testApiClient(
          client: MockClient((request) async {
            seen = request;
            return http.Response('', 204);
          }),
          store: store,
        ),
      );

      await api.revokeDevice('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb');
      expect(seen!.method, 'DELETE');
      expect(
        seen!.url.path,
        ApiPaths.device('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),
      );
    });

    test('fetchDevices lee used/limit/items', () async {
      final store = await _authedStore();
      final api = AccountApi(
        testApiClient(
          client: MockClient((request) async {
            expect(request.method, 'GET');
            expect(request.url.path, ApiPaths.devices);
            return jsonResponse({
              'used': 1,
              'limit': 3,
              'items': [
                {
                  'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
                  'platform': 'ANDROID',
                  'deviceName': 'Mi celular',
                  'status': 'ACTIVE',
                  'current': true,
                },
              ],
            }, 200);
          }),
          store: store,
        ),
      );

      final page = await api.fetchDevices();
      expect(page.used, 1);
      expect(page.limit, 3);
      expect(page.items.single.current, isTrue);
    });
  });
}
