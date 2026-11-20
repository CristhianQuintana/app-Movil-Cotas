import 'package:appcotasiptv/features/account/domain/account_subscription.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mergeSubscription no pisa dispositivos con streams XUI', () {
    const profile = UserProfile(
      id: 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
      username: 'linea.demo',
      role: 'CUSTOMER',
      mfaEnabled: false,
      maxDevices: 3,
      connectedSessions: 1,
    );

    final merged = profile.mergeSubscription(
      const AccountSubscription(
        maxConnections: 10,
        activeConnections: 0,
        maxDevices: null,
        activeDevices: null,
        displayName: 'Cliente Demo',
      ),
    );

    expect(merged.fullName, 'Cliente Demo');
    expect(merged.maxDevices, 3);
    expect(merged.connectedSessions, 1);
    expect(merged.connectionsUsageLabel, '1 / 3');
  });

  test('mergeSubscription sí aplica campos de dispositivos', () {
    const profile = UserProfile(
      id: 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
      username: 'linea.demo',
      role: 'CUSTOMER',
      mfaEnabled: false,
      maxDevices: 3,
      connectedSessions: 0,
    );

    final merged = profile.mergeSubscription(
      const AccountSubscription(maxDevices: 3, activeDevices: 2),
    );

    expect(merged.connectedSessions, 2);
    expect(merged.connectionsUsageLabel, '2 / 3');
  });
}
