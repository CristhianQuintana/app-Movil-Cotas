import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Almacén cifrado compartido (sesión + onboarding) para que sobreviva al cierre
/// de la app en Android/iOS.
abstract final class CotasSecureStorage {
  static const FlutterSecureStorage instance = FlutterSecureStorage(
    aOptions: AndroidOptions(
      // Por defecto es true y borra TODO el almacén ante un error de Keystore,
      // lo que hace perder la sesión al reabrir la app.
      resetOnError: false,
      storageNamespace: 'cotas_iptv',
      preferencesKeyPrefix: 'cotas_iptv_',
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
      synchronizable: false,
    ),
  );
}
