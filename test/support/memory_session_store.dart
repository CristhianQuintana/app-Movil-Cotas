import 'dart:convert';

import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';

final class MemorySessionStore implements SessionStore {
  final Map<String, String> values = {};

  @override
  Future<void> clear() async {
    values.clear();
  }

  @override
  Future<StoredSession?> read() async {
    final access = values['access'];
    final refresh = values['refresh'];
    final expires = values['expires'];
    final type = values['type'];
    if (access == null && refresh == null && expires == null && type == null) {
      return null;
    }
    final expiry = DateTime.tryParse(expires ?? '')?.toUtc();
    if (access == null ||
        access.isEmpty ||
        refresh == null ||
        refresh.isEmpty ||
        expiry == null ||
        type != 'Bearer') {
      values.clear();
      return null;
    }
    return StoredSession(
      accessToken: access,
      refreshToken: refresh,
      accessExpiresAt: expiry,
      tokenType: 'Bearer',
    );
  }

  @override
  Future<void> write(StoredSession session) async {
    values
      ..['access'] = session.accessToken
      ..['refresh'] = session.refreshToken
      ..['expires'] = session.accessExpiresAt.toUtc().toIso8601String()
      ..['type'] = session.tokenType;
  }

  @override
  Future<void> writeProfile(UserProfile profile) async {
    values['profile'] = jsonEncode({
      'id': profile.id,
      'username': profile.username,
      'role': profile.role,
      'mfaEnabled': profile.mfaEnabled,
      'fullName': profile.fullName,
      'planName': profile.planName,
      'accountStatus': profile.accountStatus,
      'expiresAt': profile.expiresAt?.toUtc().toIso8601String(),
      'maxDevices': profile.maxDevices,
      'connectedSessions': profile.connectedSessions,
      'lastVerifiedAt': profile.lastVerifiedAt?.toUtc().toIso8601String(),
      'subscriptionSource': profile.subscriptionSource,
      'email': profile.email,
      'photoUrl': profile.photoUrl,
    });
  }

  @override
  Future<UserProfile?> readProfile() async {
    final raw = values['profile'];
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final json = jsonDecode(raw);
      if (json is! Map) {
        return null;
      }
      final id = json['id'];
      final username = json['username'];
      final role = json['role'];
      final mfaEnabled = json['mfaEnabled'];
      if (id is! String ||
          username is! String ||
          role is! String ||
          mfaEnabled is! bool) {
        return null;
      }
      return UserProfile(
        id: id,
        username: username,
        role: role,
        mfaEnabled: mfaEnabled,
        fullName: json['fullName'] as String?,
        planName: json['planName'] as String?,
        accountStatus: json['accountStatus'] as String?,
        expiresAt: DateTime.tryParse('${json['expiresAt'] ?? ''}')?.toUtc(),
        maxDevices: (json['maxDevices'] as num?)?.toInt(),
        connectedSessions: (json['connectedSessions'] as num?)?.toInt(),
        lastVerifiedAt:
            DateTime.tryParse('${json['lastVerifiedAt'] ?? ''}')?.toUtc(),
        subscriptionSource: json['subscriptionSource'] as String?,
        email: json['email'] as String?,
        photoUrl: json['photoUrl'] as String?,
      );
    } on Object {
      return null;
    }
  }
}
