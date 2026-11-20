import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/account/domain/linked_device.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  test('al desaparecer un TV ajeno emite aviso de cierre remoto', () async {
    var calls = 0;
    final store = MemorySessionStore();
    await store.write(
      StoredSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        accessExpiresAt: DateTime.utc(2026, 12, 1),
        tokenType: 'Bearer',
      ),
    );

    final deps = testDependencies(
      store: store,
      client: MockClient((request) async {
        if (!request.url.path.endsWith('/devices')) {
          return jsonResponse({'ok': true}, 200);
        }
        calls += 1;
        if (calls == 1) {
          return jsonResponse({
            'used': 2,
            'limit': 3,
            'items': [
              {
                'id': 'phone-1',
                'platform': 'ANDROID',
                'deviceName': 'Mi celular',
                'status': 'ACTIVE',
                'current': true,
              },
              {
                'id': 'tv-1',
                'platform': 'TV',
                'deviceName': 'Sala TV',
                'status': 'ACTIVE',
                'current': false,
              },
            ],
          }, 200);
        }
        return jsonResponse({
          'used': 1,
          'limit': 3,
          'items': [
            {
              'id': 'phone-1',
              'platform': 'ANDROID',
              'deviceName': 'Mi celular',
              'status': 'ACTIVE',
              'current': true,
            },
          ],
        }, 200);
      }),
    );

    final devices = deps.devicesController;
    LinkedDevice? remote;
    devices.onRemoteDeviceLogout = (device) => remote = device;

    await devices.refresh(silent: true, detectRemovals: false);
    expect(devices.items, hasLength(2));

    await devices.refresh(silent: true, detectRemovals: true);
    expect(devices.items, hasLength(1));
    expect(remote?.id, 'tv-1');
    expect(remote?.deviceName, 'Sala TV');

    final notice = devices.takePendingNotice();
    expect(notice, isNotNull);
    expect(notice!.message, contains('Sala TV'));
  });

  test('no vuelve a avisar el mismo dispositivo en el ciclo siguiente', () async {
    var calls = 0;
    final store = MemorySessionStore();
    await store.write(
      StoredSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        accessExpiresAt: DateTime.utc(2026, 12, 1),
        tokenType: 'Bearer',
      ),
    );

    final deps = testDependencies(
      store: store,
      client: MockClient((request) async {
        if (!request.url.path.endsWith('/devices')) {
          return jsonResponse({'ok': true}, 200);
        }
        calls += 1;
        if (calls == 1) {
          return jsonResponse({
            'used': 2,
            'limit': 3,
            'items': [
              {
                'id': 'phone-1',
                'platform': 'ANDROID',
                'deviceName': 'Mi celular',
                'status': 'ACTIVE',
                'current': true,
              },
              {
                'id': 'tv-1',
                'platform': 'TV',
                'deviceName': 'Sala TV',
                'status': 'ACTIVE',
                'current': false,
              },
            ],
          }, 200);
        }
        return jsonResponse({
          'used': 1,
          'limit': 3,
          'items': [
            {
              'id': 'phone-1',
              'platform': 'ANDROID',
              'deviceName': 'Mi celular',
              'status': 'ACTIVE',
              'current': true,
            },
          ],
        }, 200);
      }),
    );

    final devices = deps.devicesController;
    var logoutCount = 0;
    devices.onRemoteDeviceLogout = (_) => logoutCount += 1;

    await devices.refresh(silent: true, detectRemovals: false);
    await devices.refresh(silent: true, detectRemovals: true);
    await devices.refresh(silent: true, detectRemovals: true);

    expect(logoutCount, 1);
  });
}
