import 'dart:io';

/// Normaliza URLs de iconos/pósters.
///
/// - En producción/staging: no reescribe a LAN (fuera de COTAS no abriría).
/// - En desarrollo: opcionalmente reescribe IPs públicas XUI → panel LAN.
/// - Nunca altera URLs ya proxificadas (`/media/asset`) ni HTTPS del API.
abstract final class MediaUrlRewrite {
  static const preferredHost = '10.10.0.100';

  /// Activar solo en `APP_ENV=development` (ver [AppDependencies]).
  static bool enabled = false;

  /// Hosts públicos conocidos del panel XUI (histórico + variantes).
  static const _rewriteHosts = {
    '192.141.98.91',
  };

  static String? rewrite(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) {
      return raw;
    }
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return value;
    }
    // Proxy firmado de la API pública: usar tal cual (HTTPS, ticket en query).
    if (uri.path.contains('/media/asset')) {
      return value;
    }
    if (!enabled) {
      return value;
    }
    if (!_shouldRewrite(uri.host)) {
      return value;
    }
    return uri.replace(host: preferredHost).toString();
  }

  static Uri rewriteUri(Uri uri) {
    if (uri.path.contains('/media/asset')) {
      return uri;
    }
    if (!enabled || !_shouldRewrite(uri.host)) {
      return uri;
    }
    return uri.replace(host: preferredHost);
  }

  static bool _shouldRewrite(String host) {
    if (host.isEmpty || host == preferredHost) {
      return false;
    }
    if (_rewriteHosts.contains(host)) {
      return true;
    }
    final address = InternetAddress.tryParse(host);
    if (address == null || address.type != InternetAddressType.IPv4) {
      return false;
    }
    return !_isPrivateOrLoopback(address);
  }

  static bool _isPrivateOrLoopback(InternetAddress address) {
    if (address.isLoopback) {
      return true;
    }
    final parts = address.rawAddress;
    if (parts.length != 4) {
      return false;
    }
    final a = parts[0];
    final b = parts[1];
    if (a == 10) {
      return true;
    }
    if (a == 172 && b >= 16 && b <= 31) {
      return true;
    }
    if (a == 192 && b == 168) {
      return true;
    }
    if (a == 169 && b == 254) {
      return true;
    }
    return false;
  }
}
