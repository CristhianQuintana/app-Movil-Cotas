import 'dart:convert';

import 'package:appcotasiptv/core/security/cotas_secure_storage.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Access y refresh en el almacén cifrado de la plataforma. No guarda la contraseña.
final class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? CotasSecureStorage.instance;

  final FlutterSecureStorage _storage;

  static const _access = 'cotas.iptv.accessToken';
  static const _refresh = 'cotas.iptv.refreshToken';
  static const _expires = 'cotas.iptv.accessExpiresAt';
  static const _type = 'cotas.iptv.tokenType';
  static const _profile = 'cotas.iptv.profile';

  @override
  Future<StoredSession?> read() async {
    try {
      final access = await _storage.read(key: _access);
      final refresh = await _storage.read(key: _refresh);
      final expires = await _storage.read(key: _expires);
      final type = await _storage.read(key: _type);
      if (access == null &&
          refresh == null &&
          expires == null &&
          type == null) {
        return null;
      }
      final expiry = DateTime.tryParse(expires ?? '')?.toUtc();
      if (access == null ||
          access.isEmpty ||
          refresh == null ||
          refresh.isEmpty ||
          expiry == null ||
          type?.toLowerCase() != 'bearer') {
        await clear();
        return null;
      }
      return StoredSession(
        accessToken: access,
        refreshToken: refresh,
        accessExpiresAt: expiry,
        tokenType: 'Bearer',
      );
    } on Object {
      // No borrar ante errores transitorios de lectura.
      return null;
    }
  }

  @override
  Future<void> write(StoredSession session) async {
    if (session.accessToken.isEmpty ||
        session.refreshToken.isEmpty ||
        session.tokenType.toLowerCase() != 'bearer') {
      throw ArgumentError('La sesión no está completa.');
    }
    await _storage.write(key: _access, value: session.accessToken);
    await _storage.write(key: _refresh, value: session.refreshToken);
    await _storage.write(
      key: _expires,
      value: session.accessExpiresAt.toUtc().toIso8601String(),
    );
    await _storage.write(key: _type, value: 'Bearer');
  }

  @override
  Future<void> writeProfile(UserProfile profile) async {
    final payload = jsonEncode({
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
    await _storage.write(key: _profile, value: payload);
  }

  @override
  Future<UserProfile?> readProfile() async {
    try {
      final raw = await _storage.read(key: _profile);
      if (raw == null || raw.isEmpty) {
        return null;
      }
      final json = jsonDecode(raw);
      if (json is! Map) {
        return null;
      }
      final id = json['id'];
      final username = json['username'];
      final role = json['role'];
      final mfaEnabled = json['mfaEnabled'];
      if (id is! String ||
          id.isEmpty ||
          username is! String ||
          username.isEmpty ||
          role is! String ||
          role.isEmpty ||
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

  @override
  Future<void> clear() async {
    await _storage.delete(key: _access);
    await _storage.delete(key: _refresh);
    await _storage.delete(key: _expires);
    await _storage.delete(key: _type);
    await _storage.delete(key: _profile);
  }
}
