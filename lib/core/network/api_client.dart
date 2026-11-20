import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate;
import 'dart:typed_data';

import 'package:appcotasiptv/core/config/app_config.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/logging/safe_logger.dart';
import 'package:appcotasiptv/core/network/correlation_id.dart';
import 'package:http/http.dart' as http;

typedef AccessTokenReader = Future<String?> Function();

final class ApiResponse {
  const ApiResponse({
    required this.statusCode,
    required this.json,
    required this.correlationId,
  });

  final int statusCode;
  final Object? json;
  final String? correlationId;
}

/// Cliente REST hacia la API COTAS. No sigue redirecciones ni pone credenciales en la URL.
final class ApiClient {
  ApiClient({
    required this.config,
    required this.httpClient,
    required this.logger,
    this.readAccessToken,
    this.maxResponseBytes = 1024 * 1024,
    this.retryDelay = const Duration(milliseconds: 400),
    String Function()? correlationIdFactory,
  }) : correlationIdFactory = correlationIdFactory ?? newCorrelationId;

  final AppConfig config;
  final http.Client httpClient;
  final SafeLogger logger;
  final AccessTokenReader? readAccessToken;
  final int maxResponseBytes;
  final Duration retryDelay;
  final String Function() correlationIdFactory;

  Future<ApiResponse> send({
    required String method,
    required String path,
    Map<String, String>? query,
    Object? jsonBody,
    bool authenticated = false,
    String? bearer,
    bool allowRetry = false,
    Duration? connectTimeout,
    Duration? receiveTimeout,
    Uri? origin,
  }) async {
    try {
      return await _once(
        method: method,
        path: path,
        query: query,
        jsonBody: jsonBody,
        authenticated: authenticated,
        bearer: bearer,
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
        origin: origin,
      );
    } on NetworkFailure {
      if (!_canRetry(method, allowRetry)) {
        rethrow;
      }
    } on TimeoutFailure {
      if (!_canRetry(method, allowRetry)) {
        rethrow;
      }
    }
    await Future<void>.delayed(retryDelay);
    return _once(
      method: method,
      path: path,
      query: query,
      jsonBody: jsonBody,
      authenticated: authenticated,
      bearer: bearer,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
      origin: origin,
    );
  }

  bool _canRetry(String method, bool allowRetry) {
    return allowRetry && method.toUpperCase() == 'GET';
  }

  Future<ApiResponse> _once({
    required String method,
    required String path,
    required Map<String, String>? query,
    required Object? jsonBody,
    required bool authenticated,
    String? bearer,
    Duration? connectTimeout,
    Duration? receiveTimeout,
    Uri? origin,
  }) async {
    final request = http.Request(method, _resolve(path, query, origin: origin));
    request.followRedirects = false;
    request.maxRedirects = 0;
    request.headers['Accept'] = 'application/json';
    request.headers['User-Agent'] = 'CotasIptv/${config.appVersion}';
    request.headers['X-Correlation-Id'] = correlationIdFactory();
    if (jsonBody != null) {
      // RFC 8259: JSON is UTF-8; no charset parameter. Prefer bodyBytes so the
      // payload cannot be dropped/re-encoded via the latin1/text body path.
      final payload = utf8.encode(jsonEncode(jsonBody));
      request.headers['Content-Type'] = 'application/json';
      request.bodyBytes = payload;
    }
    if (authenticated) {
      final token = (bearer != null && bearer.isNotEmpty)
          ? bearer
          : await readAccessToken?.call();
      if (token == null || token.isEmpty) {
        throw const MissingSessionFailure();
      }
      request.headers['Authorization'] = 'Bearer $token';
    }

    final http.StreamedResponse streamed;
    try {
      streamed = await httpClient
          .send(request)
          .timeout(connectTimeout ?? config.connectTimeout);
    } on TimeoutException {
      logger.debug(path, code: 'TIMEOUT');
      throw const TimeoutFailure();
    } on http.ClientException catch (error) {
      final failure = _mapClientException(error);
      logger.debug(path, code: failure is TlsFailure ? 'TLS' : 'NETWORK');
      throw failure;
    }

    if (streamed.statusCode >= 300 && streamed.statusCode < 400) {
      logger.debug(path, statusCode: streamed.statusCode, code: 'REDIRECT');
      throw const RedirectFailure();
    }

    final announced = streamed.contentLength;
    if (announced != null && announced > maxResponseBytes) {
      throw const PayloadTooLargeFailure();
    }

    final List<int> bytes;
    try {
      bytes = await _readLimited(streamed)
          .timeout(receiveTimeout ?? config.receiveTimeout);
    } on TimeoutException {
      logger.debug(path, code: 'TIMEOUT');
      throw const TimeoutFailure();
    }
    final correlationId = correlationIdOrNull(
      streamed.headers['x-correlation-id'],
    );
    if (streamed.statusCode >= 400) {
      final failure = _failureFromBody(
        streamed.statusCode,
        bytes,
        correlationId,
        streamed.headers['retry-after'],
      );
      logger.debug(
        path,
        statusCode: streamed.statusCode,
        code: failure.code,
        detail: failure.safeDetail,
      );
      throw failure;
    }
    logger.debug(path, statusCode: streamed.statusCode);
    return ApiResponse(
      statusCode: streamed.statusCode,
      json: _decodeSuccess(streamed.statusCode, bytes),
      correlationId: correlationId,
    );
  }

  Uri _resolve(String path, Map<String, String>? query, {Uri? origin}) {
    if (!path.startsWith('/api/v1/') ||
        path.contains('..') ||
        path.contains('?') ||
        path.contains('#') ||
        path.contains(' ')) {
      throw ArgumentError('Ruta de API inválida.');
    }
    if (query != null) {
      for (final key in query.keys) {
        final normalized = key.toLowerCase();
        if (normalized.contains('token') ||
            normalized == 'password' ||
            normalized == 'authorization') {
          throw ArgumentError('La consulta no puede transportar credenciales.');
        }
      }
    }
    return (origin ?? config.apiBaseUrl).replace(
      path: path,
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  Future<List<int>> _readLimited(http.StreamedResponse streamed) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in streamed.stream) {
      if (builder.length + chunk.length > maxResponseBytes) {
        throw const PayloadTooLargeFailure();
      }
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  Object? _decodeSuccess(int statusCode, List<int> bytes) {
    if (statusCode == 204 || bytes.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const MalformedResponseFailure();
    }
  }

  ApiFailure _failureFromBody(
    int statusCode,
    List<int> bytes,
    String? headerCorrelationId,
    String? retryAfterHeader,
  ) {
    Object? decoded;
    try {
      decoded = bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes));
    } on FormatException {
      decoded = null;
    }
    final body = decoded is Map ? decoded : const <String, Object?>{};
    final code = body['code'];
    final bodyCorrelation = body['correlationId'];
    final message = body['message'];
    return ApiFailure(
      statusCode: statusCode,
      code: code is String && code.isNotEmpty ? code : 'INTERNAL_ERROR',
      correlationId:
          headerCorrelationId ??
          correlationIdOrNull(
            bodyCorrelation is String ? bodyCorrelation : null,
          ),
      safeDetail: _safeValidationDetail(
        message is String ? message : null,
        body['details'],
      ),
      retryAfter: _parseRetryAfter(retryAfterHeader),
    );
  }

  Duration? _parseRetryAfter(String? value) {
    final header = value?.trim();
    if (header == null || header.isEmpty) {
      return null;
    }
    final seconds = int.tryParse(header);
    if (seconds != null) {
      return seconds < 0 ? null : Duration(seconds: seconds);
    }
    try {
      final delay = HttpDate.parse(header).difference(DateTime.now().toUtc());
      return delay.isNegative ? Duration.zero : delay;
    } on FormatException {
      return null;
    }
  }

  /// Solo nombres de campo / reglas públicas; nunca valores ni credenciales.
  static String? _safeValidationDetail(String? message, Object? details) {
    final parts = <String>[];
    if (message != null &&
        message.isNotEmpty &&
        message.length <= 120 &&
        !message.toLowerCase().contains('password') &&
        !message.toLowerCase().contains('token')) {
      parts.add(message);
    }
    if (details is List) {
      for (final item in details) {
        if (item is! Map) {
          continue;
        }
        final field = item['field'];
        final rules = item['rules'];
        if (field is! String || field.isEmpty || field.length > 32) {
          continue;
        }
        final normalized = field.toLowerCase();
        if (normalized.contains('password') ||
            normalized.contains('token') ||
            normalized.contains('secret')) {
          parts.add('$field=[redacted]');
          continue;
        }
        if (rules is List && rules.isNotEmpty) {
          final ruleText = rules
              .whereType<String>()
              .where((rule) => RegExp(r'^[A-Za-z0-9_]{1,32}$').hasMatch(rule))
              .take(4)
              .join(',');
          parts.add(ruleText.isEmpty ? field : '$field:$ruleText');
        } else {
          parts.add(field);
        }
      }
    }
    if (parts.isEmpty) {
      return null;
    }
    final joined = parts.join(' | ');
    return joined.length <= 180 ? joined : joined.substring(0, 180);
  }

  AppFailure _mapClientException(http.ClientException error) {
    final text = error.message.toLowerCase();
    if (text.contains('certificate') ||
        text.contains('handshake') ||
        text.contains('tls')) {
      return const TlsFailure();
    }
    return const NetworkFailure();
  }
}
