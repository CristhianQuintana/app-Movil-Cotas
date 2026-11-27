import 'package:appcotasiptv/core/config/google_oauth.dart';

/// Entorno de ejecución. No oculta secretos: la URL de la API se puede extraer del paquete.
enum AppEnvironment {
  development,
  staging,
  production;

  static AppEnvironment parse(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'development':
        return AppEnvironment.development;
      case 'staging':
        return AppEnvironment.staging;
      case 'production':
        return AppEnvironment.production;
      default:
        throw AppConfigException(
          'APP_ENV debe ser development, staging o production.',
        );
    }
  }

  String get label {
    switch (this) {
      case AppEnvironment.development:
        return 'Desarrollo';
      case AppEnvironment.staging:
        return 'Pruebas';
      case AppEnvironment.production:
        return 'Producción';
    }
  }

  bool get isPublicDeployment =>
      this == AppEnvironment.staging || this == AppEnvironment.production;
}

final class AppConfigException implements Exception {
  const AppConfigException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Origen de la API. El prefijo `/api/v1` lo agrega el cliente, no esta URL.
final class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.connectTimeout,
    required this.receiveTimeout,
    required this.appVersion,
    this.googleServerClientId = '',
  });

  final AppEnvironment environment;
  final Uri apiBaseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final String appVersion;

  /// Cliente OAuth web para canjear el ID token de Google. Vacío si no se compiló.
  final String googleServerClientId;

  /// API pública (Internet). Informe 2026-11-04.
  static const publicApiOrigin = 'https://api.cotasperu.com';

  /// Origen por defecto sin `API_BASE_URL`: API pública (Internet).
  /// LAN interna solo si se pasa explícito, p. ej.
  /// `--dart-define=API_BASE_URL=http://10.10.0.31:3100`.
  static const localDevelopmentOrigin = publicApiOrigin;

  /// Servidor de pruebas en red interna (Compose sin TLS).
  static const internalTestHost = '10.10.0.31';

  /// Login de línea (Acceso COTAS). El backend mira la IP del peer TCP y
  /// solo acepta la red `10.10.0.0/16` en este origen directo.
  static final cotasLineLoginOrigin = Uri.parse('http://10.10.0.31:3100');

  /// Línea de pruebas. El backend omite la red corporativa solo para este usuario.
  static const demoLineUsername = 'demo123';

  /// Contraseña publicada de la línea demo. Solo arma la URL si el backend
  /// rechaza el ticket de reproducción.
  static const demoLinePassword = 'demo123';

  /// El login demo sale siempre por la API pública.
  static final demoLineLoginOrigin = Uri.parse(publicApiOrigin);

  /// Panel demo con IP pública. STREAM CODE ya reproduce desde aquí.
  static final demoPanelOrigin = Uri.parse('http://200.3.195.11');

  static bool isDemoLineUsername(String username) =>
      username.trim() == demoLineUsername;

  static const _loopbackHosts = {'localhost', '127.0.0.1', '::1', '10.0.2.2'};

  /// Hosts prohibidos en staging/producción (informe API pública).
  static const _forbiddenPublicHosts = {
    '10.10.0.31',
    '192.141.98.18',
    '192.141.98.91',
    '10.10.0.100',
    'localhost',
    '127.0.0.1',
    '::1',
    '10.0.2.2',
  };

  static AppConfig resolve({String? environmentName, String? apiBaseUrl}) {
    final environment = AppEnvironment.parse(
      environmentName ??
          const String.fromEnvironment('APP_ENV', defaultValue: 'development'),
    );
    final configured =
        (apiBaseUrl ?? const String.fromEnvironment('API_BASE_URL')).trim();
    final raw = configured.isEmpty
        ? (environment == AppEnvironment.development
              ? localDevelopmentOrigin
              : publicApiOrigin)
        : configured;
    if (raw.isEmpty) {
      throw const AppConfigException(
        'Falta API_BASE_URL. Fuera de desarrollo la URL es obligatoria y debe usar HTTPS.',
      );
    }
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw const AppConfigException(
        'API_BASE_URL no es una URL absoluta válida.',
      );
    }
    if (uri.userInfo.isNotEmpty) {
      throw const AppConfigException(
        'API_BASE_URL no puede incluir usuario ni contraseña.',
      );
    }
    if (uri.query.isNotEmpty || uri.fragment.isNotEmpty) {
      throw const AppConfigException(
        'API_BASE_URL no puede incluir consulta ni fragmento.',
      );
    }
    // Acepta origen o `…/api/v1` del informe público; el path se descarta.
    if (!_isAllowedBasePath(uri.path)) {
      throw const AppConfigException(
        'API_BASE_URL debe ser solo el origen (p. ej. https://api.cotasperu.com). '
        'El cliente añade /api/v1.',
      );
    }
    final https = uri.scheme == 'https';
    final http = uri.scheme == 'http';
    if (!https && !http) {
      throw const AppConfigException('API_BASE_URL solo admite http o https.');
    }
    if (!https && !_allowsCleartext(environment, uri.host)) {
      throw const AppConfigException(
        'HTTP solo se permite en desarrollo hacia loopback, emulador, LAN privada o 10.10.0.31. Producción y staging exigen HTTPS.',
      );
    }
    final host = uri.host.toLowerCase();
    if (environment.isPublicDeployment && _forbiddenPublicHosts.contains(host)) {
      throw const AppConfigException(
        'API_BASE_URL de staging/producción no puede usar hosts LAN, localhost ni IPs de prueba internas. Use https://api.cotasperu.com.',
      );
    }
    if (environment.isPublicDeployment && !https) {
      throw const AppConfigException(
        'Staging y producción exigen HTTPS (api.cotasperu.com).',
      );
    }
    return AppConfig(
      environment: environment,
      apiBaseUrl: Uri(
        scheme: uri.scheme,
        host: uri.host,
        port: uri.hasPort ? uri.port : null,
      ),
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 30),
      appVersion: '1.0.0',
      googleServerClientId: const String.fromEnvironment(
        'GOOGLE_SERVER_CLIENT_ID',
        defaultValue: CotasGoogleOAuth.webClientId,
      ).trim(),
    );
  }

  static bool _isAllowedBasePath(String path) {
    if (path.isEmpty || path == '/') {
      return true;
    }
    final normalized = path.endsWith('/') && path.length > 1
        ? path.substring(0, path.length - 1)
        : path;
    return normalized == '/api/v1';
  }

  /// HTTP sin TLS solo en desarrollo y solo a destinos de laboratorio documentados.
  static bool _allowsCleartext(AppEnvironment environment, String host) {
    if (environment != AppEnvironment.development) {
      return false;
    }
    final normalized = host.toLowerCase();
    if (_loopbackHosts.contains(normalized)) {
      return true;
    }
    if (normalized == internalTestHost) {
      return true;
    }
    return _isPrivateIpv4(normalized);
  }

  static bool _isPrivateIpv4(String host) {
    final parts = host.split('.');
    if (parts.length != 4) {
      return false;
    }
    final octets = <int>[];
    for (final part in parts) {
      final value = int.tryParse(part);
      if (value == null || value < 0 || value > 255) {
        return false;
      }
      octets.add(value);
    }
    if (octets[0] == 10) {
      return true;
    }
    if (octets[0] == 192 && octets[1] == 168) {
      return true;
    }
    if (octets[0] == 172 && octets[1] >= 16 && octets[1] <= 31) {
      return true;
    }
    return false;
  }
}
