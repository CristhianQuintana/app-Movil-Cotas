import 'package:appcotasiptv/features/account/domain/linked_device.dart';

enum DevicePlatformFilter { all, tv, android, ios, web, other }

enum DeviceTimeFilter { any, hour, day, week, month, older }

enum DeviceStatusFilter { all, active, inactive }

enum DeviceSort { name, lastSeen, registered }

final class DeviceFilters {
  const DeviceFilters({
    this.query = '',
    this.platform = DevicePlatformFilter.all,
    this.lastSeen = DeviceTimeFilter.any,
    this.registered = DeviceTimeFilter.any,
    this.status = DeviceStatusFilter.all,
    this.sort = DeviceSort.lastSeen,
  });

  final String query;
  final DevicePlatformFilter platform;
  final DeviceTimeFilter lastSeen;
  final DeviceTimeFilter registered;
  final DeviceStatusFilter status;
  final DeviceSort sort;

  bool get isDefault =>
      query.trim().isEmpty &&
      platform == DevicePlatformFilter.all &&
      lastSeen == DeviceTimeFilter.any &&
      registered == DeviceTimeFilter.any &&
      status == DeviceStatusFilter.all &&
      sort == DeviceSort.lastSeen;

  int get activeCount {
    var n = 0;
    if (query.trim().isNotEmpty) n++;
    if (platform != DevicePlatformFilter.all) n++;
    if (lastSeen != DeviceTimeFilter.any) n++;
    if (registered != DeviceTimeFilter.any) n++;
    if (status != DeviceStatusFilter.all) n++;
    if (sort != DeviceSort.lastSeen) n++;
    return n;
  }

  DeviceFilters copyWith({
    String? query,
    DevicePlatformFilter? platform,
    DeviceTimeFilter? lastSeen,
    DeviceTimeFilter? registered,
    DeviceStatusFilter? status,
    DeviceSort? sort,
  }) {
    return DeviceFilters(
      query: query ?? this.query,
      platform: platform ?? this.platform,
      lastSeen: lastSeen ?? this.lastSeen,
      registered: registered ?? this.registered,
      status: status ?? this.status,
      sort: sort ?? this.sort,
    );
  }

  List<LinkedDevice> apply(List<LinkedDevice> source, {DateTime? now}) {
    final clock = now ?? DateTime.now();
    final needle = query.trim().toLowerCase();
    var list = source.where((device) {
      if (needle.isNotEmpty) {
        final hay =
            '${device.deviceName} ${device.platform} ${device.platformLabel}'
                .toLowerCase();
        if (!hay.contains(needle)) {
          return false;
        }
      }
      if (!_matchesPlatform(device)) {
        return false;
      }
      if (!_matchesStatus(device)) {
        return false;
      }
      if (!_matchesTime(device.lastSeenAt, lastSeen, clock)) {
        return false;
      }
      if (!_matchesTime(device.createdAt, registered, clock)) {
        return false;
      }
      return true;
    }).toList();

    list.sort((a, b) {
      switch (sort) {
        case DeviceSort.name:
          return a.deviceName.toLowerCase().compareTo(b.deviceName.toLowerCase());
        case DeviceSort.lastSeen:
          return _compareDateDesc(a.lastSeenAt, b.lastSeenAt);
        case DeviceSort.registered:
          return _compareDateDesc(a.createdAt, b.createdAt);
      }
    });
    return list;
  }

  bool _matchesPlatform(LinkedDevice device) {
    final p = device.platform.toUpperCase();
    switch (platform) {
      case DevicePlatformFilter.all:
        return true;
      case DevicePlatformFilter.tv:
        return p == 'TV';
      case DevicePlatformFilter.android:
        return p == 'ANDROID';
      case DevicePlatformFilter.ios:
        return p == 'IOS';
      case DevicePlatformFilter.web:
        return p == 'WEB';
      case DevicePlatformFilter.other:
        return p != 'TV' && p != 'ANDROID' && p != 'IOS' && p != 'WEB';
    }
  }

  bool _matchesStatus(LinkedDevice device) {
    switch (status) {
      case DeviceStatusFilter.all:
        return true;
      case DeviceStatusFilter.active:
        return device.isActive;
      case DeviceStatusFilter.inactive:
        return !device.isActive;
    }
  }

  bool _matchesTime(DateTime? value, DeviceTimeFilter filter, DateTime now) {
    if (filter == DeviceTimeFilter.any) {
      return true;
    }
    if (value == null) {
      return filter == DeviceTimeFilter.older;
    }
    final age = now.difference(value.toLocal());
    switch (filter) {
      case DeviceTimeFilter.any:
        return true;
      case DeviceTimeFilter.hour:
        return age <= const Duration(hours: 1);
      case DeviceTimeFilter.day:
        return age <= const Duration(hours: 24);
      case DeviceTimeFilter.week:
        return age <= const Duration(days: 7);
      case DeviceTimeFilter.month:
        return age <= const Duration(days: 30);
      case DeviceTimeFilter.older:
        return age > const Duration(days: 30);
    }
  }

  int _compareDateDesc(DateTime? a, DateTime? b) {
    if (a == null && b == null) {
      return 0;
    }
    if (a == null) {
      return 1;
    }
    if (b == null) {
      return -1;
    }
    return b.compareTo(a);
  }
}
