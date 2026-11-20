import 'package:appcotasiptv/features/account/domain/device_filters.dart';
import 'package:appcotasiptv/features/account/domain/linked_device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 11, 6, 18);

  LinkedDevice device({
    required String id,
    required String name,
    String platform = 'TV',
    bool current = false,
    DateTime? lastSeenAt,
    DateTime? createdAt,
    String status = 'ACTIVE',
  }) {
    return LinkedDevice(
      id: id,
      deviceName: name,
      platform: platform,
      status: status,
      current: current,
      lastSeenAt: lastSeenAt,
      createdAt: createdAt,
    );
  }

  test('filtra por tipo TV y búsqueda', () {
    final items = [
      device(id: '1', name: 'cuarto02', platform: 'TV'),
      device(id: '2', name: 'Mi celular', platform: 'ANDROID', current: true),
    ];
    final filtered = const DeviceFilters(
      query: 'cuarto',
      platform: DevicePlatformFilter.tv,
    ).apply(items, now: now);
    expect(filtered, hasLength(1));
    expect(filtered.single.deviceName, 'cuarto02');
  });

  test('filtra última conexión > 24h como older', () {
    final items = [
      device(
        id: '1',
        name: 'viejo',
        lastSeenAt: now.subtract(const Duration(days: 40)),
      ),
      device(
        id: '2',
        name: 'nuevo',
        lastSeenAt: now.subtract(const Duration(hours: 2)),
      ),
    ];
    final filtered = const DeviceFilters(
      lastSeen: DeviceTimeFilter.older,
    ).apply(items, now: now);
    expect(filtered.map((d) => d.id), ['1']);
  });
}
