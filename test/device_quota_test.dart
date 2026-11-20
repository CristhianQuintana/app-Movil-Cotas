import 'package:appcotasiptv/features/account/domain/device_quota.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lee used/limit de GET /devices', () {
    final quota = DeviceQuota.fromJson({'used': 1, 'limit': 3});
    expect(quota.used, 1);
    expect(quota.limit, 3);
  });

  test('lee nested devices + aliases de /me', () {
    final quota = DeviceQuota.fromJson({
      'devices': {'used': 2, 'limit': 3},
      'username': 'linea.demo',
    });
    expect(quota.used, 2);
    expect(quota.limit, 3);

    final me = DeviceQuota.fromJson({
      'connectedSessions': 1,
      'maxDevices': 3,
    });
    expect(me.used, 1);
    expect(me.limit, 3);
  });

  test('mergeDeviceQuota completa huecos del perfil', () {
    const profile = UserProfile(
      id: 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
      username: 'linea.demo',
      role: 'CUSTOMER',
      mfaEnabled: false,
    );
    final merged = profile.mergeDeviceQuota(
      const DeviceQuota(used: 1, limit: 3),
    );
    expect(merged.connectionsUsageLabel, '1 / 3');
  });
}
