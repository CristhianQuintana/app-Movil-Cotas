import 'dart:convert';

/// Obtiene un Google ID token. La sesión de la app sigue siendo la de COTAS.
abstract class GoogleIdentityClient {
  bool get isConfigured;

  /// `null` si la persona cancela. Nunca devuelve el token de sesión COTAS.
  Future<String?> requestIdToken();

  /// Cierra la cuenta Google local. No toca los tokens COTAS.
  Future<void> signOut();

  /// Correo y foto de la cuenta elegida. No forman parte del token de sesión.
  String? get accountEmail => null;

  String? get accountPhotoUrl => null;
}

final class DisabledGoogleIdentity implements GoogleIdentityClient {
  const DisabledGoogleIdentity();

  @override
  bool get isConfigured => false;

  @override
  Future<String?> requestIdToken() async => null;

  @override
  Future<void> signOut() async {}

  @override
  String? get accountEmail => null;

  @override
  String? get accountPhotoUrl => null;
}

/// `true` si el ID token no trae `exp` o vence en menos de un minuto.
/// No verifica la firma: solo evita reenviar un token que Google ya venció.
bool googleIdTokenNeedsRefresh(String idToken, DateTime now) {
  final parts = idToken.split('.');
  if (parts.length < 2) {
    return true;
  }
  try {
    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    if (payload is! Map) {
      return true;
    }
    final exp = payload['exp'];
    final seconds = exp is int ? exp : int.tryParse('$exp');
    if (seconds == null) {
      return true;
    }
    final expiry = DateTime.fromMillisecondsSinceEpoch(
      seconds * 1000,
      isUtc: true,
    );
    return !expiry.isAfter(now.toUtc().add(const Duration(seconds: 60)));
  } on Object {
    return true;
  }
}

final class GoogleIdentityException implements Exception {
  const GoogleIdentityException();
}
