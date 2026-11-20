import 'package:appcotasiptv/core/config/google_oauth.dart';
import 'package:appcotasiptv/features/session/application/google_identity_client.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Google Sign-In nativo en Android. El ID token solo se entrega al backend COTAS.
final class GoogleSignInIdentityClient implements GoogleIdentityClient {
  GoogleSignInIdentityClient(this._serverClientId)
    : assert(_serverClientId != CotasGoogleOAuth.androidClientId);

  final String _serverClientId;
  GoogleSignIn? _signIn;
  String? _accountEmail;
  String? _accountPhotoUrl;

  @override
  String? get accountEmail => _accountEmail;

  @override
  String? get accountPhotoUrl => _accountPhotoUrl;

  @override
  bool get isConfigured => _serverClientId.isNotEmpty;

  @override
  Future<String?> requestIdToken() async {
    if (!isConfigured) {
      throw const GoogleIdentityException();
    }
    try {
      final signIn = _signIn ??= GoogleSignIn(
        scopes: const <String>['email'],
        serverClientId: _serverClientId,
      );
      // Cierra la selección previa para que siempre aparezca el selector.
      try {
        await signIn.signOut();
      } on Object {
        // El selector sigue pudiendo abrirse.
      }
      final account = await signIn.signIn();
      if (account == null) {
        return null;
      }
      _accountEmail = account.email;
      _accountPhotoUrl = account.photoUrl;
      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const GoogleIdentityException();
      }
      return idToken;
    } on GoogleIdentityException {
      rethrow;
    } on Object {
      throw const GoogleIdentityException();
    }
  }

  @override
  Future<void> signOut() async {
    final signIn = _signIn;
    if (signIn == null) {
      return;
    }
    try {
      await signIn.signOut();
    } on Object {
      // El cierre de la sesión COTAS no depende de Google.
    }
  }
}
