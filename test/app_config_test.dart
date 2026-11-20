import 'package:appcotasiptv/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('desarrollo sin URL usa la API pública HTTPS', () {
    final config = AppConfig.resolve(
      environmentName: 'development',
      apiBaseUrl: '',
    );

    expect(config.apiBaseUrl, Uri.parse('https://api.cotasperu.com'));
    expect(config.environment, AppEnvironment.development);
  });

  test(
    'desarrollo acepta HTTP en loopback, emulador, LAN y servidor interno',
    () {
      final emulator = AppConfig.resolve(
        environmentName: 'development',
        apiBaseUrl: 'http://10.0.2.2:3100',
      );
      final lan = AppConfig.resolve(
        environmentName: 'development',
        apiBaseUrl: 'http://192.168.1.20:3100',
      );
      final internal = AppConfig.resolve(
        environmentName: 'development',
        apiBaseUrl: 'http://10.10.0.31:3100',
      );

      expect(emulator.apiBaseUrl.host, '10.0.2.2');
      expect(lan.apiBaseUrl.host, '192.168.1.20');
      expect(internal.apiBaseUrl.host, AppConfig.internalTestHost);
      expect(
        () => AppConfig.resolve(
          environmentName: 'development',
          apiBaseUrl: 'http://8.8.8.8:3100',
        ),
        throwsA(isA<AppConfigException>()),
      );
    },
  );

  test('producción sin URL usa la API pública HTTPS', () {
    final production = AppConfig.resolve(
      environmentName: 'production',
      apiBaseUrl: '',
    );
    expect(production.apiBaseUrl, Uri.parse('https://api.cotasperu.com'));
    expect(production.environment, AppEnvironment.production);
  });

  test('acepta API_BASE_URL con sufijo /api/v1 del informe', () {
    final config = AppConfig.resolve(
      environmentName: 'production',
      apiBaseUrl: 'https://api.cotasperu.com/api/v1',
    );
    expect(config.apiBaseUrl, Uri.parse('https://api.cotasperu.com'));
  });

  test('pruebas y producción rechazan HTTP y hosts LAN', () {
    expect(
      () => AppConfig.resolve(
        environmentName: 'staging',
        apiBaseUrl: 'http://10.10.0.31:3100',
      ),
      throwsA(isA<AppConfigException>()),
    );
    expect(
      () => AppConfig.resolve(
        environmentName: 'staging',
        apiBaseUrl: 'http://api.cotasperu.com',
      ),
      throwsA(isA<AppConfigException>()),
    );
    expect(
      () => AppConfig.resolve(
        environmentName: 'production',
        apiBaseUrl: 'https://10.10.0.31',
      ),
      throwsA(isA<AppConfigException>()),
    );
    final production = AppConfig.resolve(
      environmentName: 'production',
      apiBaseUrl: 'https://api.cotasperu.com',
    );
    expect(production.apiBaseUrl.scheme, 'https');
  });

  test('la URL no admite credenciales, consulta ni paths distintos de /api/v1', () {
    expect(
      () => AppConfig.resolve(
        environmentName: 'production',
        apiBaseUrl: 'https://user:secret@api.ejemplo.invalid',
      ),
      throwsA(isA<AppConfigException>()),
    );
    expect(
      () => AppConfig.resolve(
        environmentName: 'production',
        apiBaseUrl: 'https://api.ejemplo.invalid/v2',
      ),
      throwsA(isA<AppConfigException>()),
    );
    expect(
      () => AppConfig.resolve(
        environmentName: 'production',
        apiBaseUrl: 'https://api.ejemplo.invalid/?token=abc',
      ),
      throwsA(isA<AppConfigException>()),
    );
  });
}
