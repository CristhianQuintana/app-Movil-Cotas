import 'package:appcotasiptv/core/parsing/flexible_parsers.dart';

/// Cupo de dispositivos con sesión (`x / y` del perfil).
final class DeviceQuota {
  const DeviceQuota({this.used, this.limit});

  final int? used;
  final int? limit;

  bool get hasAny => used != null || limit != null;

  /// Extrae enteros desde `/auth/me`, `/account/subscription` o `/devices`.
  factory DeviceQuota.fromJson(Map<String, Object?> json) {
    final nested = _asMap(json['devices']) ??
        _asMap(json['deviceQuota']) ??
        _asMap(json['quota']) ??
        _asMap(json['sessions']);

    final merged = <String, Object?>{...json};
    if (nested != null) {
      for (final entry in nested.entries) {
        merged.putIfAbsent(entry.key, () => entry.value);
      }
    }

    return DeviceQuota(
      used: FlexibleParsers.integer(
        FlexibleParsers.first(merged, const [
          'connectedSessions',
          'connectedDevices',
          'activeDevices',
          'active_devices',
          'loggedInDevices',
          'activeSessions',
          'active_sessions',
          'sessionCount',
          'used',
          'usedDevices',
          'used_devices',
        ]),
      ),
      limit: FlexibleParsers.integer(
        FlexibleParsers.first(merged, const [
          'maxDevices',
          'max_devices',
          'allowedDevices',
          'deviceLimit',
          'maxSessions',
          'limit',
          'deviceLimitCount',
        ]),
      ),
    );
  }

  static Map<String, Object?>? _asMap(Object? value) {
    if (value is! Map) {
      return null;
    }
    return value.map((key, item) => MapEntry('$key', item));
  }
}
