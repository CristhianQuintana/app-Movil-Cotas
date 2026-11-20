import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/network/api_client.dart';

/// Registra el token FCM del dispositivo de sesión (`PUT /devices/push-token`).
final class PushDeviceApi {
  PushDeviceApi(this._client);

  final ApiClient _client;

  /// Envía el token FCM. Sin token no hay nada que registrar (FCM opcional en cliente).
  Future<void> register({
    required String platform,
    required String appVersion,
    String? pushToken,
    String? deviceModel,
  }) async {
    final token = pushToken?.trim();
    if (token == null || token.isEmpty) {
      return;
    }
    await _client.send(
      method: 'PUT',
      path: ApiPaths.pushToken,
      authenticated: true,
      jsonBody: {
        'token': token,
        'platform': platform,
        // Campos extra ignorables por el backend; útiles si amplían el contrato.
        'appVersion': appVersion,
        if (deviceModel != null && deviceModel.isNotEmpty)
          'deviceModel': deviceModel,
      },
    );
  }
}
