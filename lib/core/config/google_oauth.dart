/// Identificadores OAuth públicos del proyecto COTAS.
/// No son secretos: el cliente Android lo resuelve Play Services con el
/// paquete `com.cotasperu.iptv` y el SHA-1 registrado. El cliente web se
/// pasa como `serverClientId` para obtener el ID token que valida el backend.
abstract final class CotasGoogleOAuth {
  static const androidClientId =
      '652893487449-he614hftcqj3cspvsa5md846fp0vac95.apps.googleusercontent.com';

  static const webClientId =
      '652893487449-jcgsi4g4eao15vjgp2vq91npfjqo4r4p.apps.googleusercontent.com';
}
