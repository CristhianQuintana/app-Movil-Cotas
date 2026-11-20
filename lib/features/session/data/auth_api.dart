import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/core/parsing/flexible_parsers.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/account/domain/device_quota.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';

/// Respuesta de login ya filtrada. El token de enrolamiento no se conserva.
sealed class RemoteLogin {
  const RemoteLogin();
}

final class RemoteLoginSession extends RemoteLogin {
  const RemoteLoginSession(this.session);

  final StoredSession session;
}

final class RemoteLoginRejected extends RemoteLogin {
  const RemoteLoginRejected();
}

final class AuthApi {
  const AuthApi(this._client, {DateTime Function()? now})
    : _now = now ?? _defaultNow;

  final ApiClient _client;
  final DateTime Function() _now;

  Future<RemoteLogin> login({
    required String username,
    required String password,
    required String deviceId,
    String platform = 'android',
    Uri? origin,
  }) async {
    final response = await _client.send(
      method: 'POST',
      path: ApiPaths.login,
      origin: origin,
      jsonBody: {
        'username': username.trim(),
        'password': password,
        'deviceId': deviceId,
        'platform': platform,
      },
    );
    return _remoteLogin(response.json);
  }

  /// Alta de cuenta COTAS. No sustituye el login de línea XUI.
  Future<RemoteLogin> register({
    required String email,
    required String password,
    required String displayName,
    required String deviceId,
    String platform = 'android',
  }) async {
    final response = await _client.send(
      method: 'POST',
      path: ApiPaths.register,
      jsonBody: {
        'email': email.trim(),
        'password': password,
        'displayName': displayName.trim(),
        'deviceId': deviceId,
        'platform': platform,
      },
    );
    return _remoteLogin(response.json);
  }

  /// Canjea el ID token de Google por una sesión COTAS. No persiste el ID token.
  Future<RemoteLogin> loginWithGoogle({
    required String idToken,
    required String deviceId,
    String platform = 'android',
  }) async {
    final response = await _client.send(
      method: 'POST',
      path: ApiPaths.google,
      jsonBody: {
        'idToken': idToken,
        'deviceId': deviceId,
        'platform': platform,
      },
    );
    return _remoteLogin(response.json);
  }

  /// Vincula Google a una cuenta COTAS ya existente. No persiste el ID token.
  Future<RemoteLogin> linkGoogle({
    required String idToken,
    required String password,
    required String deviceId,
    String platform = 'android',
  }) async {
    final response = await _client.send(
      method: 'POST',
      path: ApiPaths.googleLink,
      jsonBody: {
        'idToken': idToken,
        'password': password,
        'deviceId': deviceId,
        'platform': platform,
      },
    );
    return _remoteLogin(response.json);
  }

  RemoteLogin _remoteLogin(Object? json) {
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    final type = json['type'];
    if (type == 'mfa_enrollment_required') {
      return const RemoteLoginRejected();
    }
    if (type != 'authenticated') {
      throw const MalformedResponseFailure();
    }
    return RemoteLoginSession(_sessionFrom(json));
  }

  Future<StoredSession> refresh(String refreshToken) async {
    final response = await _client.send(
      method: 'POST',
      path: ApiPaths.refresh,
      jsonBody: {'refreshToken': refreshToken},
    );
    final body = response.json;
    if (body is! Map) {
      throw const MalformedResponseFailure();
    }
    return _sessionFrom(body);
  }

  Future<void> logout({String? bearer}) async {
    await _client.send(
      method: 'POST',
      path: ApiPaths.logout,
      authenticated: true,
      bearer: bearer,
    );
  }

  Future<UserProfile> me({String? bearer}) async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.me,
      authenticated: true,
      bearer: bearer,
    );
    return _profileFrom(response.json);
  }

  StoredSession _sessionFrom(Map<dynamic, dynamic> body) {
    final access = body['accessToken'];
    final refresh = body['refreshToken'];
    final expiresIn = body['expiresIn'];
    final tokenType = body['tokenType'];
    if (access is! String ||
        access.isEmpty ||
        refresh is! String ||
        refresh.isEmpty ||
        expiresIn is! int ||
        expiresIn <= 0 ||
        expiresIn > 60 * 60 * 24 * 30 ||
        tokenType is! String ||
        tokenType.toLowerCase() != 'bearer') {
      throw const MalformedResponseFailure();
    }
    return StoredSession(
      accessToken: access,
      refreshToken: refresh,
      accessExpiresAt: _now().toUtc().add(Duration(seconds: expiresIn)),
      tokenType: 'Bearer',
    );
  }
}

UserProfile _profileFrom(Object? json) {
  if (json is! Map) {
    throw const MalformedResponseFailure();
  }
  final id = json['id'];
  final username = json['username'];
  final role = json['role'];
  final mfaEnabled = json['mfaEnabled'];
  final roleText = role is String ? role : '';
  if (id is! String ||
      id.isEmpty ||
      id.length > 64 ||
      username is! String ||
      username.isEmpty ||
      username.length > 100 ||
      !RegExp(r'^[A-Z_]{1,32}$').hasMatch(roleText) ||
      mfaEnabled is! bool) {
    throw const MalformedResponseFailure();
  }
  return UserProfile(
    id: id,
    username: username,
    role: roleText,
    mfaEnabled: mfaEnabled,
    fullName: FlexibleParsers.string(
      FlexibleParsers.first(json, const [
        'displayName',
        'display_name',
        'fullName',
        'name',
      ]),
    ),
    planName: FlexibleParsers.string(
      FlexibleParsers.first(json, const ['planName', 'plan']),
    ),
    accountStatus: FlexibleParsers.string(
      FlexibleParsers.first(json, const [
        'accountStatus',
        'account_status',
        'status',
      ]),
    ),
    expiresAt: FlexibleParsers.date(
      FlexibleParsers.first(json, const [
        'expiresAt',
        'expirationDate',
        'exp_date',
        'expDate',
        'expireAt',
        'expiry',
      ]),
    ),
    // Cupo de dispositivos con sesión (no streams XUI active_cons).
    maxDevices: DeviceQuota.fromJson(
      json.map((key, value) => MapEntry('$key', value)),
    ).limit,
    connectedSessions: DeviceQuota.fromJson(
      json.map((key, value) => MapEntry('$key', value)),
    ).used,
    email: FlexibleParsers.string(
      FlexibleParsers.first(json, const ['email', 'mail']),
    ),
    photoUrl: FlexibleParsers.string(
      FlexibleParsers.first(json, const [
        'photoUrl',
        'photo_url',
        'picture',
        'avatarUrl',
        'avatar',
      ]),
    ),
    lastVerifiedAt: FlexibleParsers.date(
      FlexibleParsers.first(json, const [
        'lastVerifiedAt',
        'last_verified_at',
      ]),
    ),
    subscriptionSource: FlexibleParsers.string(
      FlexibleParsers.first(json, const ['subscriptionSource', 'source']),
    ),
  );
}

DateTime _defaultNow() => DateTime.now().toUtc();
