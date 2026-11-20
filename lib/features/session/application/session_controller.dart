import 'dart:async';

import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/session/application/google_identity_client.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:appcotasiptv/features/session/domain/account_credentials.dart';
import 'package:appcotasiptv/features/session/domain/credential_rules.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';
import 'package:flutter/foundation.dart';

enum SessionPhase { restoring, anonymous, submitting, authenticated, failure }

final class SessionController extends ChangeNotifier {
  SessionController(this._auth);

  final AuthRepository _auth;
  SessionPhase phase = SessionPhase.restoring;
  UserProfile? profile;
  String? message;
  bool googleLinkRequired = false;
  String? _pendingGoogleIdToken;

  bool get hasPendingGoogleLink =>
      googleLinkRequired &&
      _pendingGoogleIdToken != null &&
      _pendingGoogleIdToken!.isNotEmpty;

  Future<void> restore() async {
    phase = SessionPhase.restoring;
    message = null;
    notifyListeners();

    // 1) Perfil en disco ya: la UI no espera a /auth/me.
    final cached = await _auth.cachedProfileIfSessionExists();
    if (cached != null) {
      profile = cached;
      phase = SessionPhase.authenticated;
      message = null;
      notifyListeners();
      // 2) Refresco en segundo plano (no bloquea el home).
      unawaited(_refreshProfileInBackground());
      return;
    }

    try {
      profile = await _auth.currentProfile();
      phase = SessionPhase.authenticated;
      message = null;
    } on MissingSessionFailure {
      profile = null;
      phase = SessionPhase.anonymous;
      message = null;
    } on NetworkFailure catch (error) {
      profile = null;
      phase = SessionPhase.failure;
      message = error.userMessage;
    } on ApiFailure catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        profile = null;
        phase = SessionPhase.anonymous;
        message = error.statusCode == 401
            ? UiText.sessionExpired
            : error.userMessage;
      } else {
        profile = null;
        phase = SessionPhase.failure;
        message = error.userMessage;
      }
    } on AppFailure catch (error) {
      profile = null;
      phase = SessionPhase.failure;
      message = error.userMessage;
    }
    notifyListeners();
  }

  Future<void> _refreshProfileInBackground() async {
    try {
      final next = await _auth.currentProfile();
      if (phase != SessionPhase.authenticated) {
        return;
      }
      profile = await _keepAccountPresentation(profile, next);
      message = null;
      notifyListeners();
    } on MissingSessionFailure {
      profile = null;
      phase = SessionPhase.anonymous;
      message = UiText.sessionExpired;
      notifyListeners();
    } on ApiFailure catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        profile = null;
        phase = SessionPhase.anonymous;
        message = UiText.sessionExpired;
        notifyListeners();
      }
      // Otros errores: se mantiene el perfil en caché.
    } on AppFailure {
      // Red u otros: se mantiene el perfil en caché.
    }
  }

  /// Cuenta COTAS por correo. No abre la línea XUI.
  Future<void> loginWithEmail({
    required String email,
    required String password,
  }) async {
    if (phase == SessionPhase.submitting) {
      return;
    }
    _clearGoogleLink();
    final validation = accountLoginValidationError(
      email: email,
      password: password,
    );
    if (validation != null) {
      phase = SessionPhase.failure;
      message = validation;
      notifyListeners();
      return;
    }
    phase = SessionPhase.submitting;
    message = null;
    notifyListeners();
    try {
      final outcome = await _auth.login(username: email.trim(), password: password);
      _applyLoginOutcome(outcome);
    } on AppFailure catch (error) {
      _fail(error);
    } on Object {
      profile = null;
      phase = SessionPhase.failure;
      message = UiText.loginUnavailable;
    }
    notifyListeners();
  }

  /// Registro de cuenta COTAS. Usa el mismo almacén de sesión que el login.
  Future<void> registerAccount({
    required String displayName,
    required String email,
    required String password,
  }) async {
    if (phase == SessionPhase.submitting) {
      return;
    }
    _clearGoogleLink();
    final validation = accountRegisterValidationError(
      displayName: displayName,
      email: email,
      password: password,
    );
    if (validation != null) {
      phase = SessionPhase.failure;
      message = validation;
      notifyListeners();
      return;
    }
    phase = SessionPhase.submitting;
    message = null;
    notifyListeners();
    try {
      final outcome = await _auth.register(
        email: email.trim(),
        password: password,
        displayName: displayName.trim(),
      );
      _applyLoginOutcome(outcome);
    } on AppFailure catch (error) {
      _fail(error);
    } on Object {
      profile = null;
      phase = SessionPhase.failure;
      message = UiText.loginUnavailable;
    }
    notifyListeners();
  }

  /// El ID token solo vive en memoria hasta canjearlo o vincularlo.
  Future<void> loginWithGoogleIdToken(String idToken) async {
    if (phase == SessionPhase.submitting) {
      return;
    }
    if (idToken.isEmpty) {
      phase = SessionPhase.failure;
      message = messageForGoogle('GOOGLE_TOKEN_INVALID');
      notifyListeners();
      return;
    }
    phase = SessionPhase.submitting;
    message = null;
    googleLinkRequired = false;
    notifyListeners();
    try {
      final outcome = await _auth.loginWithGoogle(idToken: idToken);
      _pendingGoogleIdToken = null;
      _applyLoginOutcome(outcome);
    } on ApiFailure catch (error) {
      if (error.statusCode == 409 && error.code == 'ACCOUNT_LINK_REQUIRED') {
        _pendingGoogleIdToken = idToken;
        googleLinkRequired = true;
        profile = null;
        phase = SessionPhase.failure;
        message = error.userMessage;
      } else {
        _pendingGoogleIdToken = null;
        googleLinkRequired = false;
        _fail(error);
      }
    } on AppFailure catch (error) {
      _pendingGoogleIdToken = null;
      googleLinkRequired = false;
      _fail(error);
    } on Object {
      _pendingGoogleIdToken = null;
      googleLinkRequired = false;
      profile = null;
      phase = SessionPhase.failure;
      message = UiText.loginUnavailable;
    }
    notifyListeners();
  }

  Future<void> linkGoogleAccount(
    String password, {
    Future<String?> Function()? refreshIdToken,
  }) async {
    if (phase == SessionPhase.submitting) {
      return;
    }
    var idToken = _pendingGoogleIdToken;
    if (idToken == null || idToken.isEmpty) {
      googleLinkRequired = false;
      phase = SessionPhase.failure;
      message = messageForGoogle('GOOGLE_TOKEN_INVALID');
      notifyListeners();
      return;
    }
    if (password.isEmpty || password.length > 128) {
      phase = SessionPhase.failure;
      message = 'Ingresa la contraseña de tu cuenta COTAS.';
      notifyListeners();
      return;
    }
    if (refreshIdToken != null &&
        googleIdTokenNeedsRefresh(idToken, DateTime.now())) {
      final fresh = await _replaceGoogleToken(refreshIdToken);
      if (fresh == null) {
        return;
      }
      idToken = fresh;
    }
    phase = SessionPhase.submitting;
    message = null;
    notifyListeners();
    try {
      LoginOutcome outcome;
      try {
        outcome = await _auth.linkGoogle(idToken: idToken, password: password);
      } on ApiFailure catch (error) {
        if (error.code != 'GOOGLE_TOKEN_INVALID' || refreshIdToken == null) {
          rethrow;
        }
        final fresh = await _replaceGoogleToken(refreshIdToken);
        if (fresh == null) {
          return;
        }
        outcome = await _auth.linkGoogle(idToken: fresh, password: password);
      }
      _clearGoogleLink();
      _applyLoginOutcome(outcome);
    } on ApiFailure catch (error) {
      if (error.code == 'GOOGLE_TOKEN_INVALID') {
        _clearGoogleLink();
      }
      _fail(error);
    } on AppFailure catch (error) {
      _fail(error);
    } on Object {
      profile = null;
      phase = SessionPhase.failure;
      message = UiText.loginUnavailable;
    }
    notifyListeners();
  }

  /// Sale de la vinculación sin crear sesión.
  void cancelGoogleLink() {
    if (phase == SessionPhase.submitting || phase == SessionPhase.authenticated) {
      return;
    }
    _clearGoogleLink();
    phase = SessionPhase.anonymous;
    message = null;
    notifyListeners();
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    if (phase == SessionPhase.submitting) {
      return;
    }
    final validation = credentialValidationError(
      username: username,
      password: password,
    );
    if (validation != null) {
      phase = SessionPhase.failure;
      message = validation;
      notifyListeners();
      return;
    }
    phase = SessionPhase.submitting;
    message = null;
    notifyListeners();
    try {
      final outcome = await _auth.login(
        username: username.trim(),
        password: password,
      );
      if (outcome is LoginSuccess) {
        profile = outcome.profile;
        phase = SessionPhase.authenticated;
        message = null;
      } else {
        profile = null;
        phase = SessionPhase.failure;
        message = UiText.invalidCredentials;
      }
    } on AppFailure catch (error) {
      profile = null;
      phase = SessionPhase.failure;
      // Nunca exponer hosts, puertos ni detalles internos al cliente.
      message = error is NetworkFailure || error is TimeoutFailure
          ? UiText.loginUnavailable
          : error.userMessage;
    } on Object {
      profile = null;
      phase = SessionPhase.failure;
      message = UiText.loginUnavailable;
    }
    notifyListeners();
  }

  Future<void> rememberPresentation({String? email, String? photoUrl}) async {
    final current = profile;
    if (current == null || phase != SessionPhase.authenticated) {
      return;
    }
    final nextEmail = email == null || email.trim().isEmpty
        ? current.email
        : email.trim();
    final nextPhoto = photoUrl == null || photoUrl.trim().isEmpty
        ? current.photoUrl
        : photoUrl.trim();
    if (nextEmail == current.email && nextPhoto == current.photoUrl) {
      return;
    }
    final next = current.copyWith(email: nextEmail, photoUrl: nextPhoto);
    profile = next;
    await _auth.saveProfile(next);
    notifyListeners();
  }

  Future<void> logout() async {
    phase = SessionPhase.submitting;
    notifyListeners();
    try {
      await _auth.logout();
    } finally {
      profile = null;
      _clearGoogleLink();
      phase = SessionPhase.anonymous;
      message = null;
      notifyListeners();
    }
  }

  void _applyLoginOutcome(LoginOutcome outcome) {
    if (outcome is LoginSuccess) {
      profile = outcome.profile;
      phase = SessionPhase.authenticated;
      message = null;
      googleLinkRequired = false;
      return;
    }
    profile = null;
    phase = SessionPhase.failure;
    message = UiText.invalidCredentials;
  }

  void _fail(AppFailure error) {
    profile = null;
    phase = SessionPhase.failure;
    message = error is NetworkFailure || error is TimeoutFailure
        ? UiText.loginUnavailable
        : error.userMessage;
  }

  void reportLocalFailure(String text) {
    if (phase == SessionPhase.authenticated || phase == SessionPhase.submitting) {
      return;
    }
    phase = SessionPhase.failure;
    message = text;
    notifyListeners();
  }

  void _clearGoogleLink() {
    googleLinkRequired = false;
    _pendingGoogleIdToken = null;
  }

  Future<String?> _replaceGoogleToken(
    Future<String?> Function() refreshIdToken,
  ) async {
    try {
      final fresh = await refreshIdToken();
      if (fresh == null || fresh.isEmpty) {
        _clearGoogleLink();
        phase = SessionPhase.failure;
        message = messageForGoogle('GOOGLE_TOKEN_INVALID');
        notifyListeners();
        return null;
      }
      _pendingGoogleIdToken = fresh;
      return fresh;
    } on Object {
      _clearGoogleLink();
      phase = SessionPhase.failure;
      message = messageForGoogle('GOOGLE_TOKEN_INVALID');
      notifyListeners();
      return null;
    }
  }

  String messageForGoogle(String code) => messageForApiCode(code);

  /// Recarga `/auth/me` + `/account/subscription` (p. ej. al abrir Perfil).
  Future<void> refreshProfile() async {
    if (phase != SessionPhase.authenticated) {
      return;
    }
    try {
      profile = await _keepAccountPresentation(
        profile,
        await _auth.currentProfile(),
      );
      message = null;
      notifyListeners();
    } on AppFailure catch (error) {
      // Mantener perfil cacheado; solo avisar si no hay nada.
      if (profile == null) {
        message = error.userMessage;
        notifyListeners();
      }
    } on Object {
      // Ignorar: la UI sigue con el snapshot local.
    }
  }

  /// El refresco de /auth/me no puede cambiar la cuenta por el usuario de la línea.
  Future<UserProfile> _keepAccountPresentation(
    UserProfile? current,
    UserProfile next,
  ) async {
    if (current == null) {
      return next;
    }
    final email = _filled(next.email) ?? _filled(current.email);
    final photo = _filled(next.photoUrl) ?? _filled(current.photoUrl);
    final kept = next.id == current.id
        ? next
        : current;
    final merged = email == kept.email && photo == kept.photoUrl
        ? kept
        : kept.copyWith(email: email, photoUrl: photo);
    if (merged.id != next.id ||
        merged.username != next.username ||
        merged.email != next.email ||
        merged.photoUrl != next.photoUrl) {
      await _auth.saveProfile(merged);
    }
    return merged;
  }

  String? _filled(String? value) {
    final text = value?.trim();
    if (text == null || text.isEmpty) {
      return null;
    }
    return text;
  }

  /// Actualiza el perfil en memoria (p. ej. cupo tras vincular/cerrar dispositivo).
  void applyLocalProfile(UserProfile next) {
    profile = next;
    notifyListeners();
  }
}
