import 'package:appcotasiptv/features/session/domain/user_profile.dart';

/// Sesión mínima. No tiene campo de contraseña y su texto no incluye los tokens.
final class StoredSession {
  const StoredSession({
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
    required this.tokenType,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime accessExpiresAt;
  final String tokenType;

  static const refreshSkew = Duration(seconds: 15);

  bool accessNeedsRefresh(DateTime now) {
    return !now.toUtc().isBefore(accessExpiresAt.toUtc().subtract(refreshSkew));
  }

  @override
  String toString() => 'StoredSession(tokenType: $tokenType)';
}

abstract class SessionStore {
  Future<StoredSession?> read();

  Future<void> write(StoredSession session);

  Future<void> clear();

  /// Perfil cacheado para restaurar la UI si hay tokens pero falla la red.
  Future<void> writeProfile(UserProfile profile);

  Future<UserProfile?> readProfile();
}
