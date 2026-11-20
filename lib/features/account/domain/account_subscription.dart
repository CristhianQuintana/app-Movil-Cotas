import 'package:appcotasiptv/core/parsing/flexible_parsers.dart';

/// Snapshot de la línea IPTV (`GET /api/v1/account/subscription`).
final class AccountSubscription {
  const AccountSubscription({
    this.displayName,
    this.username,
    this.expiresAt,
    this.maxConnections,
    this.activeConnections,
    this.maxDevices,
    this.activeDevices,
    this.status,
    this.lastVerifiedAt,
    this.source,
  });

  final String? displayName;
  final String? username;
  final DateTime? expiresAt;

  /// Cupo de streams XUI (no usar en el contador de dispositivos del perfil).
  final int? maxConnections;
  final int? activeConnections;

  /// Cupo de dispositivos con sesión (si el backend lo envía aquí).
  final int? maxDevices;
  final int? activeDevices;

  final String? status;
  final DateTime? lastVerifiedAt;

  /// `live` = consultado a XUI; `cache` = último snapshot en BD.
  final String? source;

  factory AccountSubscription.fromJson(Map<String, Object?> json) {
    final nested = _asMap(json['userInfo']) ??
        _asMap(json['user_info']) ??
        _asMap(json['subscription']) ??
        _asMap(json['data']);
    final merged = <String, Object?>{...json};
    if (nested != null) {
      for (final entry in nested.entries) {
        merged.putIfAbsent(entry.key, () => entry.value);
      }
    }

    return AccountSubscription(
      displayName: FlexibleParsers.string(
        FlexibleParsers.first(merged, const [
          'displayName',
          'display_name',
          'name',
          'fullName',
        ]),
      ),
      username: FlexibleParsers.string(
        FlexibleParsers.first(merged, const ['username', 'user', 'line']),
      ),
      expiresAt: FlexibleParsers.date(
        FlexibleParsers.first(merged, const [
          'expiresAt',
          'expirationDate',
          'exp_date',
          'expDate',
          'expireAt',
          'expiry',
        ]),
      ),
      maxConnections: FlexibleParsers.integer(
        FlexibleParsers.first(merged, const [
          'maxConnections',
          'max_connections',
        ]),
      ),
      activeConnections: FlexibleParsers.integer(
        FlexibleParsers.first(merged, const [
          'activeConnections',
          'active_connections',
          'active_cons',
          'activeCons',
        ]),
      ),
      maxDevices: FlexibleParsers.integer(
        FlexibleParsers.first(merged, const [
          'maxDevices',
          'max_devices',
          'allowedDevices',
          'deviceLimit',
          'maxSessions',
        ]),
      ),
      activeDevices: FlexibleParsers.integer(
        FlexibleParsers.first(merged, const [
          'activeDevices',
          'active_devices',
          'connectedSessions',
          'connectedDevices',
          'loggedInDevices',
          'activeSessions',
          'sessionCount',
        ]),
      ),
      status: FlexibleParsers.string(
        FlexibleParsers.first(merged, const [
          'status',
          'accountStatus',
          'account_status',
        ]),
      ),
      lastVerifiedAt: FlexibleParsers.date(
        FlexibleParsers.first(merged, const [
          'lastVerifiedAt',
          'last_verified_at',
          'verifiedAt',
        ]),
      ),
      source: FlexibleParsers.string(
        FlexibleParsers.first(merged, const ['source', 'subscriptionSource']),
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
