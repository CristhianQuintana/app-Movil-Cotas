import 'package:flutter/foundation.dart';

/// Registro de diagnóstico. No recibe cuerpos, contraseñas ni tokens.
final class SafeLogger {
  SafeLogger({this.sink, bool? enabled}) : enabled = enabled ?? kDebugMode;

  final void Function(String line)? sink;
  final bool enabled;

  void debug(String operation, {int? statusCode, String? code, String? detail}) {
    if (!enabled) {
      return;
    }
    final buffer = StringBuffer('cotas op=$operation');
    if (statusCode != null) {
      buffer.write(' status=$statusCode');
    }
    if (code != null && _safeCode.hasMatch(code)) {
      buffer.write(' code=$code');
    }
    if (detail != null && detail.isNotEmpty) {
      buffer.write(' detail=$detail');
    }
    final line = redact(buffer.toString());
    sink?.call(line);
    debugPrint(line);
  }
}

final _safeCode = RegExp(r'^[A-Z0-9_]{1,64}$');

/// Quita credenciales si algún texto llegara al registro por error.
String redact(String input) {
  var value = input.replaceAll(
    RegExp(r'Bearer\s+\S+', caseSensitive: false),
    'Bearer [redacted]',
  );
  for (final key in const [
    'password',
    'accessToken',
    'refreshToken',
    'enrollmentToken',
    'authorization',
    'secret',
    'token',
    'idToken',
    'streamUrl',
  ]) {
    value = value.replaceAll(
      RegExp('$key\\s*[:=]\\s*\\S+', caseSensitive: false),
      '$key=[redacted]',
    );
  }
  value = value.replaceAll(
    RegExp(r'https?://\S+/(live|movie|series)/\S+', caseSensitive: false),
    'http://[stream-redacted]',
  );
  value = value.replaceAll(
    RegExp(r'https?://\S+/playback/media/\S+', caseSensitive: false),
    'http://[stream-redacted]',
  );
  return value;
}
