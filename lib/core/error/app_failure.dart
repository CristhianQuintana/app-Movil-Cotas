/// Fallos visibles para la persona. El texto sale de esta lista, no del cuerpo crudo.
sealed class AppFailure implements Exception {
  const AppFailure();

  String get userMessage;
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure();

  @override
  String get userMessage =>
      'No hay conexión con el servicio. Inténtelo de nuevo.';
}

final class TimeoutFailure extends AppFailure {
  const TimeoutFailure();

  @override
  String get userMessage =>
      'El servicio no respondió a tiempo. Inténtelo de nuevo.';
}

final class TlsFailure extends AppFailure {
  const TlsFailure();

  @override
  String get userMessage =>
      'No se pudo establecer una conexión segura. Inténtelo de nuevo.';
}

final class RedirectFailure extends AppFailure {
  const RedirectFailure();

  @override
  String get userMessage => 'No se pudo completar la operación.';
}

final class MalformedResponseFailure extends AppFailure {
  const MalformedResponseFailure();

  @override
  String get userMessage => 'No se pudo completar la operación.';
}

final class PayloadTooLargeFailure extends AppFailure {
  const PayloadTooLargeFailure();

  @override
  String get userMessage => 'No se pudo completar la operación.';
}

final class MissingSessionFailure extends AppFailure {
  const MissingSessionFailure();

  @override
  String get userMessage => 'Debe iniciar sesión de nuevo.';
}

final class ApiFailure extends AppFailure {
  const ApiFailure({
    required this.statusCode,
    required this.code,
    this.correlationId,
    this.safeDetail,
    this.retryAfter,
  });

  final int statusCode;
  final String code;
  final String? correlationId;

  /// Diagnóstico seguro (mensaje público + campos/reglas). Nunca contraseñas.
  final String? safeDetail;
  final Duration? retryAfter;

  @override
  String get userMessage {
    if (code == 'VALIDATION_ERROR') {
      final detail = safeDetail?.toLowerCase() ?? '';
      if (detail.contains('username') && detail.contains('matches')) {
        return 'Use el usuario de su línea COTAS (sin correo ni espacios).';
      }
      if (detail.contains('json')) {
        return 'No se pudo enviar el formulario. Inténtelo de nuevo.';
      }
    }
    return messageForApiCode(code);
  }
}

/// Mensajes alineados con los códigos públicos del backend. Un código desconocido no se enseña.
String messageForApiCode(String code) {
  switch (code) {
    case 'VALIDATION_ERROR':
      return 'Revise los datos e intente de nuevo.';
    case 'UNAUTHORIZED':
    case 'INVALID_CREDENTIALS':
      return 'Credenciales inválidas.';
    case 'GOOGLE_TOKEN_INVALID':
      return 'No fue posible validar Google. Inténtalo de nuevo.';
    case 'GOOGLE_EMAIL_UNVERIFIED':
      return 'La cuenta de Google debe tener el correo verificado.';
    case 'ACCOUNT_LINK_REQUIRED':
      return 'La cuenta COTAS ya existe. Vincúlala con su contraseña.';
    case 'IDENTITY_CONFLICT':
      return 'Esta cuenta de Google ya está vinculada a otra cuenta COTAS.';
    case 'LOGIN_NETWORK_RESTRICTED':
      return 'Credenciales incorrectas.';
    case 'FORBIDDEN':
      return 'No tiene permiso para esta operación.';
    case 'NOT_FOUND':
      return 'No se encontró el contenido solicitado.';
    case 'RATE_LIMITED':
      return 'Demasiadas solicitudes. Inténtelo más tarde.';
    case 'DEPENDENCY_UNAVAILABLE':
      return 'El servicio no está disponible por el momento.';
    case 'DEPENDENCY_TIMEOUT':
      return 'El servicio no respondió a tiempo. Inténtelo de nuevo.';
    case 'PLAYBACK_REFERENCE_REJECTED':
      return 'El canal está en mantenimiento.';
    case 'DEVICE_LIMIT':
      return 'Límite de dispositivos alcanzado. Cierre uno en Mis dispositivos e intente de nuevo.';
    case 'DEVICE_LINK_INVALID':
      return 'Código inválido o ya usado.';
    case 'DEVICE_LINK_EXPIRED':
      return 'El código venció.';
    case 'UNSUPPORTED_MEDIA_TYPE':
      return 'No se pudo completar la operación.';
    case 'PAYLOAD_TOO_LARGE':
    case 'UPSTREAM_INVALID_RESPONSE':
    case 'INTERNAL_ERROR':
      return 'No se pudo completar la operación.';
    default:
      return 'No se pudo completar la operación.';
  }
}
