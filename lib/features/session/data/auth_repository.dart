import 'package:appcotasiptv/core/config/app_config.dart';
import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/account/data/account_api.dart';
import 'package:appcotasiptv/features/session/data/auth_api.dart';
import 'package:appcotasiptv/features/session/data/line_session_port.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';
import 'package:flutter/foundation.dart';

/// Orquesta login, perfil y cierre. El refresh no se dispara dos veces a la vez.
final class AuthRepository {
  AuthRepository({
    required this.api,
    required this.store,
    required this.deviceIds,
    AccountApi? accountApi,
    LineSessionPort? line,
    DateTime Function()? now,
  }) : accountApi = accountApi,
       line = line ?? InactiveLineSession(),
       _now = now ?? DateTime.now;

  final AuthApi api;
  final SessionStore store;
  final DeviceIdStore deviceIds;
  final AccountApi? accountApi;
  final LineSessionPort line;
  final DateTime Function() _now;
  Future<StoredSession>? _refreshInFlight;
  Future<StoredSession>? _lineRefreshInFlight;

  Future<LoginOutcome> login({
    required String username,
    required String password,
  }) async {
    final deviceId = await deviceIds.getOrCreate();
    final outcome = await api.login(
      username: username,
      password: password,
      deviceId: deviceId,
    );
    if (outcome is! RemoteLoginSession) {
      return const LoginRejected();
    }
    return _persistAccountSession(
      outcome.session,
      email: username.contains('@') ? username.trim() : null,
    );
  }

  /// Crea la cuenta COTAS y guarda solo la sesión que devuelve el backend.
  Future<LoginOutcome> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final deviceId = await deviceIds.getOrCreate();
    final outcome = await api.register(
      email: email,
      password: password,
      displayName: displayName,
      deviceId: deviceId,
    );
    if (outcome is! RemoteLoginSession) {
      return const LoginRejected();
    }
    return _persistAccountSession(outcome.session, email: email.trim());
  }

  /// Canjea el ID token. El token de Google no se guarda.
  Future<LoginOutcome> loginWithGoogle({required String idToken}) async {
    final deviceId = await deviceIds.getOrCreate();
    final outcome = await api.loginWithGoogle(
      idToken: idToken,
      deviceId: deviceId,
    );
    if (outcome is! RemoteLoginSession) {
      return const LoginRejected();
    }
    return _persistAccountSession(outcome.session);
  }

  /// Vincula Google con la contraseña de la cuenta COTAS ya existente.
  Future<LoginOutcome> linkGoogle({
    required String idToken,
    required String password,
  }) async {
    final deviceId = await deviceIds.getOrCreate();
    final outcome = await api.linkGoogle(
      idToken: idToken,
      password: password,
      deviceId: deviceId,
    );
    if (outcome is! RemoteLoginSession) {
      return const LoginRejected();
    }
    return _persistAccountSession(outcome.session);
  }

  /// Login XUI tradicional. No sustituye los tokens de la cuenta COTAS.
  /// La línea demo sale por la API pública; el resto, por la red empresarial.
  Future<StoredSession> openLine({
    required String username,
    required String password,
  }) async {
    final deviceId = await deviceIds.getOrCreate();
    final demo = AppConfig.isDemoLineUsername(username);
    final outcome = await api.login(
      username: username,
      password: password,
      deviceId: deviceId,
      origin: demo ? AppConfig.demoLineLoginOrigin : AppConfig.cotasLineLoginOrigin,
    );
    if (outcome is! RemoteLoginSession) {
      throw const ApiFailure(statusCode: 401, code: 'INVALID_CREDENTIALS');
    }
    return outcome.session;
  }

  Future<void> saveProfile(UserProfile profile) => store.writeProfile(profile);

  Future<LoginOutcome> _persistAccountSession(
    StoredSession session, {
    String? email,
  }) async {
    line.active = false;
    await store.write(session);
    try {
      final profile = await _withPresentation(
        await _loadEnrichedProfile(),
        email: email,
      );
      await store.writeProfile(profile);
      return LoginSuccess(profile);
    } catch (_) {
      await store.clear();
      rethrow;
    }
  }

  Future<UserProfile> currentProfile() async {
    // La línea IPTV no sustituye la cuenta: /auth/me sale siempre con el token de la cuenta.
    final session = await store.read();
    if (session == null) {
      throw const MissingSessionFailure();
    }
    if (session.accessNeedsRefresh(_now())) {
      await _refresh(session);
    }
    final account = await store.read();
    if (account == null) {
      throw const MissingSessionFailure();
    }
    try {
      final profile = await _withPresentation(
        await _loadEnrichedProfile(bearer: account.accessToken),
      );
      await store.writeProfile(profile);
      return profile;
    } on ApiFailure catch (error) {
      if (error.statusCode != 401) {
        rethrow;
      }
      final latest = await store.read();
      if (latest == null) {
        rethrow;
      }
      await _refresh(latest);
      final refreshed = await store.read();
      if (refreshed == null) {
        rethrow;
      }
      final profile = await _withPresentation(
        await _loadEnrichedProfile(bearer: refreshed.accessToken),
      );
      await store.writeProfile(profile);
      return profile;
    }
  }

  Future<UserProfile> _withPresentation(
    UserProfile profile, {
    String? email,
  }) async {
    final previous = await store.readProfile();
    final keptEmail =
        _filled(profile.email) ?? _filled(email) ?? _filled(previous?.email);
    final keptPhoto = _filled(profile.photoUrl) ?? _filled(previous?.photoUrl);
    if (keptEmail == profile.email && keptPhoto == profile.photoUrl) {
      return profile;
    }
    return profile.copyWith(email: keptEmail, photoUrl: keptPhoto);
  }

  String? _filled(String? value) {
    final text = value?.trim();
    if (text == null || text.isEmpty) {
      return null;
    }
    return text;
  }

  /// Tokens + perfil local: permite reabrir la app sin pedir login si la red falla.
  Future<UserProfile?> cachedProfileIfSessionExists() async {
    final session = await store.read();
    if (session == null) {
      return null;
    }
    return store.readProfile();
  }

  Future<void> logout() async {
    final account = await store.read();
    final userId = line.accountUserId;
    final lineSession = userId == null ? null : await line.read();
    try {
      if (lineSession != null) {
        try {
          await api.logout(bearer: lineSession.accessToken);
        } on AppFailure {
          // La línea se borra en local aunque el backend no responda.
        }
      }
      line.active = false;
      if (account != null) {
        await api.logout(bearer: account.accessToken);
      }
    } on AppFailure {
      // El dispositivo queda cerrado aunque el backend no confirme la revocación.
    } finally {
      await store.clear();
      if (userId != null) {
        line.accountUserId = userId;
        try {
          await line.clear();
        } on Object {
          // La cuenta ya se cerró; la línea no debe impedir el logout local.
        }
      }
      line.active = false;
      line.accountUserId = null;
    }
  }

  /// Access token vigente (renueva si hace falta). Para el player del proxy media.
  Future<String?> currentAccessToken() async {
    await _ensureAccess();
    if (line.active) {
      return (await line.read())?.accessToken;
    }
    return (await store.read())?.accessToken;
  }

  /// Renueva el access si hace falta y reintenta una vez ante 401.
  Future<T> withAuthorizedRetry<T>(Future<T> Function() action) async {
    await _ensureAccess();
    try {
      return await action();
    } on ApiFailure catch (error) {
      if (error.statusCode != 401) {
        rethrow;
      }
      final latest = await store.read();
      if (latest == null) {
        rethrow;
      }
      await _refresh(latest);
      return action();
    }
  }

  Future<UserProfile> _loadEnrichedProfile({String? bearer}) async {
    final base = await api.me(bearer: bearer);
    final account = accountApi;
    if (account == null) {
      return base;
    }
    var profile = base;
    try {
      final subscription = await account.fetchSubscription(bearer: bearer);
      profile = profile.mergeSubscription(subscription);
    } on AppFailure {
      // Seguir con /me; el cupo puede venir de /devices.
    } on Object {
      // Seguir con /me.
    }
    // Si /me o subscription no traen el cupo de dispositivos, usar /devices.
    if (profile.maxDevices == null || profile.connectedSessions == null) {
      try {
        final quota = await account.fetchDeviceQuota(bearer: bearer);
        if (quota.hasAny) {
          profile = profile.mergeDeviceQuota(quota);
        }
      } on AppFailure {
        // Mantener lo que ya haya.
      } on Object {
        // Mantener lo que ya haya.
      }
    }
    if (kDebugMode) {
      debugPrint(
        'cotas profile devices '
        'used=${profile.connectedSessions} limit=${profile.maxDevices}',
      );
    }
    return profile;
  }

  Future<void> _ensureAccess() async {
    if (line.active) {
      await _ensureLineAccess();
      return;
    }
    final session = await store.read();
    if (session == null) {
      throw const MissingSessionFailure();
    }
    if (session.accessNeedsRefresh(_now())) {
      await _refresh(session);
    }
  }

  Future<void> _ensureLineAccess() async {
    final current = await line.read();
    if (current == null) {
      throw const MissingSessionFailure();
    }
    if (current.accessNeedsRefresh(_now())) {
      await _refreshLine(current);
    }
  }

  Future<StoredSession> _refreshLine(StoredSession current) {
    final inFlight = _lineRefreshInFlight;
    if (inFlight != null) {
      return inFlight;
    }
    final future = api.refresh(current.refreshToken).then((next) async {
      await line.writeSession(next);
      return next;
    });
    _lineRefreshInFlight = future;
    return future.whenComplete(() {
      if (identical(_lineRefreshInFlight, future)) {
        _lineRefreshInFlight = null;
      }
    });
  }

  Future<StoredSession> _refresh(StoredSession current) {
    final inFlight = _refreshInFlight;
    if (inFlight != null) {
      return inFlight;
    }
    final future = _refreshOnce(current);
    _refreshInFlight = future;
    return future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
  }

  Future<StoredSession> _refreshOnce(StoredSession current) async {
    try {
      final next = await api.refresh(current.refreshToken);
      await store.write(next);
      return next;
    } on ApiFailure catch (error) {
      // Solo borrar sesión si el refresh fue rechazado (token inválido/expirado).
      // Un fallo de red no debe borrar tokens: el próximo arranque reintenta.
      if (error.statusCode == 401 || error.statusCode == 403) {
        await store.clear();
      }
      rethrow;
    } on MissingSessionFailure {
      await store.clear();
      rethrow;
    } catch (error) {
      rethrow;
    }
  }
}
