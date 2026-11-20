import 'package:appcotasiptv/core/parsing/flexible_parsers.dart';
import 'package:appcotasiptv/features/account/domain/device_quota.dart';

/// Aparato con sesión en la cuenta (`GET /api/v1/devices`).
final class LinkedDevice {
  const LinkedDevice({
    required this.id,
    required this.platform,
    required this.deviceName,
    required this.status,
    required this.current,
    this.lastSeenAt,
    this.createdAt,
    this.access,
  });

  final String id;
  final String platform;
  final String deviceName;
  final String status;
  final bool current;
  final DateTime? lastSeenAt;
  final DateTime? createdAt;

  /// `stream`, `login` o null cuando el servidor no informa el método.
  final String? access;

  bool get isActive => status.toUpperCase() == 'ACTIVE';

  String get platformLabel {
    switch (platform.toUpperCase()) {
      case 'TV':
        return 'Televisor';
      case 'ANDROID':
        return 'Android';
      case 'IOS':
        return 'iOS';
      case 'WEB':
        return 'Web';
      default:
        return platform.isEmpty ? 'Dispositivo' : platform;
    }
  }

  factory LinkedDevice.fromJson(Map<String, Object?> json) {
    final id = FlexibleParsers.string(
          FlexibleParsers.first(json, const ['id', 'deviceId', 'device_id']),
        ) ??
        '';
    final name = FlexibleParsers.string(
          FlexibleParsers.first(json, const [
            'deviceName',
            'device_name',
            'name',
            'label',
          ]),
        ) ??
        'Dispositivo';
    final platform = FlexibleParsers.string(
          FlexibleParsers.first(json, const ['platform', 'type', 'deviceType']),
        ) ??
        '';
    final status = FlexibleParsers.string(
          FlexibleParsers.first(json, const ['status']),
        ) ??
        'ACTIVE';
    final currentRaw = FlexibleParsers.first(json, const [
      'current',
      'isCurrent',
      'is_current',
      'thisDevice',
    ]);
    final current = currentRaw == true ||
        (currentRaw is String && currentRaw.toLowerCase() == 'true');
    final accessRaw = FlexibleParsers.string(
      FlexibleParsers.first(json, const [
        'access',
        'accessMode',
        'access_mode',
        'linkMethod',
        'link_method',
        'connectionType',
        'connection_type',
      ]),
    );

    return LinkedDevice(
      id: id,
      platform: platform,
      deviceName: name,
      status: status,
      current: current,
      access: _accessCode(accessRaw),
      lastSeenAt: FlexibleParsers.date(
        FlexibleParsers.first(json, const [
          'lastSeenAt',
          'last_seen_at',
          'lastSeen',
        ]),
      ),
      createdAt: FlexibleParsers.date(
        FlexibleParsers.first(json, const [
          'createdAt',
          'created_at',
          'registeredAt',
        ]),
      ),
    );
  }
}

final class LinkedDevicesPage {
  const LinkedDevicesPage({
    required this.used,
    required this.limit,
    required this.items,
  });

  final int? used;
  final int? limit;
  final List<LinkedDevice> items;

  DeviceQuota get quota => DeviceQuota(used: used, limit: limit);

  factory LinkedDevicesPage.fromJson(Map<String, Object?> json) {
    final quota = DeviceQuota.fromJson(json);
    final rawItems = json['items'] ?? json['devices'] ?? json['data'];
    final items = <LinkedDevice>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is! Map) {
          continue;
        }
        final device = LinkedDevice.fromJson(
          item.map((key, value) => MapEntry('$key', value)),
        );
        if (device.id.isEmpty) {
          continue;
        }
        items.add(device);
      }
    }
    return LinkedDevicesPage(
      used: quota.used ?? items.where((d) => d.isActive).length,
      limit: quota.limit,
      items: items,
    );
  }
}

final class DeviceLinkApproval {
  const DeviceLinkApproval({
    required this.status,
    required this.device,
    this.used,
    this.limit,
  });

  final String status;
  final LinkedDevice device;
  final int? used;
  final int? limit;

  factory DeviceLinkApproval.fromJson(Map<String, Object?> json) {
    final deviceRaw = json['device'];
    if (deviceRaw is! Map) {
      throw const FormatException('device');
    }
    final quota = DeviceQuota.fromJson(json);
    return DeviceLinkApproval(
      status: FlexibleParsers.string(json['status']) ?? 'approved',
      device: LinkedDevice.fromJson(
        deviceRaw.map((key, value) => MapEntry('$key', value)),
      ),
      used: quota.used,
      limit: quota.limit,
    );
  }
}

String? _accessCode(String? raw) {
  if (raw == null) {
    return null;
  }
  final value = raw.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
  if (value.isEmpty) {
    return null;
  }
  if (value.contains('stream') || value == 'xtream') {
    return 'stream';
  }
  if (value == 'login' || value == 'cotas' || value == 'line') {
    return 'login';
  }
  return null;
}

/// Extrae `code` de `cotas://device-link?code=AB3K7N2P` o texto plano.
abstract final class DeviceLinkCode {
  static final RegExp pattern = RegExp(r'^[2-9A-HJ-NP-Z]{8}$');

  static String? parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri != null &&
        (uri.scheme == 'cotas' || uri.scheme == 'https' || uri.scheme == 'http')) {
      final code = (uri.queryParameters['code'] ??
              uri.queryParameters['linkCode'] ??
              '')
          .trim()
          .toUpperCase();
      if (pattern.hasMatch(code)) {
        return code;
      }
    }
    final upper = trimmed.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (pattern.hasMatch(upper)) {
      return upper;
    }
    final match = RegExp(
      r'code=([2-9A-HJ-NP-Z]{8})',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (match != null) {
      return match.group(1)!.toUpperCase();
    }
    return null;
  }
}
