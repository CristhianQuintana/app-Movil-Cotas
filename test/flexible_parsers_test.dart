import 'package:appcotasiptv/core/parsing/flexible_parsers.dart';
import 'package:appcotasiptv/features/account/domain/account_subscription.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FlexibleParsers.date', () {
    test('parses ISO string', () {
      final value = FlexibleParsers.date('2026-12-31T23:59:59.000Z');
      expect(value?.year, 2026);
      expect(value?.month, 12);
      expect(value?.day, 31);
    });

    test('parses unix seconds', () {
      // 2026-12-31 23:59:59 UTC ≈ 1798761599
      final value = FlexibleParsers.date(1798761599);
      expect(value?.isUtc, isTrue);
      expect(value?.year, 2026);
    });

    test('parses unix seconds as string', () {
      final value = FlexibleParsers.date('1798761599');
      expect(value?.year, 2026);
    });

    test('treats 0 as null', () {
      expect(FlexibleParsers.date(0), isNull);
      expect(FlexibleParsers.date('0'), isNull);
    });
  });

  group('AccountSubscription.fromJson', () {
    test('reads contract fields', () {
      final sub = AccountSubscription.fromJson({
        'displayName': 'Cliente Demo',
        'username': 'viewer.demo',
        'expiresAt': '2026-12-31T23:59:59.000Z',
        'maxConnections': 5,
        'activeConnections': 3,
        'status': 'Active',
        'source': 'live',
      });
      expect(sub.expiresAt?.year, 2026);
      expect(sub.maxConnections, 5);
      expect(sub.activeConnections, 3);
    });

    test('reads XUI-style aliases', () {
      final sub = AccountSubscription.fromJson({
        'exp_date': '1798761599',
        'max_connections': '5',
        'active_cons': '4',
        'status': 'Active',
      });
      expect(sub.expiresAt, isNotNull);
      expect(sub.maxConnections, 5);
      expect(sub.activeConnections, 4);
      expect(sub.maxDevices, isNull);
      expect(sub.activeDevices, isNull);
    });

    test('separa cupo de dispositivos del cupo de streams', () {
      final sub = AccountSubscription.fromJson({
        'maxConnections': 10,
        'activeConnections': 7,
        'maxDevices': 3,
        'activeDevices': 1,
      });
      expect(sub.maxConnections, 10);
      expect(sub.activeConnections, 7);
      expect(sub.maxDevices, 3);
      expect(sub.activeDevices, 1);
    });
  });
}
