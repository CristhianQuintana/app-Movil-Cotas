import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:appcotasiptv/features/iptv/data/xtream_parser.dart';
import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';
import 'package:http/http.dart' as http;

/// Cliente directo al panel Xtream. No pasa por la API COTAS.
final class XtreamClient {
  XtreamClient(
    this._http, {
    this.connectTimeout = const Duration(seconds: 12),
    this.receiveTimeout = const Duration(seconds: 30),
    this.maxBytes = 8 * 1024 * 1024,
  });

  final http.Client _http;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final int maxBytes;

  Future<XtreamHandshake> authenticate(XtreamCredentials credentials) async {
    try {
      final json = await _get(credentials, const {});
      return parseXtreamHandshake(json);
    } on XtreamRejectedException {
      return const XtreamRejected();
    } on _XtreamTransport {
      return const XtreamUnreachable();
    } on _XtreamPayload {
      return const XtreamBadResponse();
    }
  }

  Future<List<XtreamCategory>> categories(
    XtreamCredentials credentials,
    XtreamKind kind,
  ) async {
    final json = await _get(credentials, {'action': _categoryAction(kind)});
    if (json is! List) {
      throw const XtreamPayloadException();
    }
    return parseXtreamCategories(json);
  }

  Future<List<XtreamEntry>> entries(
    XtreamCredentials credentials,
    XtreamKind kind, {
    String? categoryId,
  }) async {
    final query = <String, String>{'action': _listAction(kind)};
    final category = categoryId?.trim();
    if (category != null && category.isNotEmpty) {
      query['category_id'] = category;
    }
    final json = await _get(credentials, query);
    if (json is! List) {
      throw const XtreamPayloadException();
    }
    return parseXtreamEntries(json, kind);
  }

  Future<XtreamSeriesDetail> series(
    XtreamCredentials credentials,
    String seriesId,
  ) async {
    final json = await _get(credentials, {
      'action': 'get_series_info',
      'series_id': seriesId,
    });
    if (json is! Map) {
      throw const XtreamPayloadException();
    }
    return parseXtreamSeries(json);
  }

  Uri streamUri({
    required XtreamCredentials credentials,
    required XtreamKind kind,
    required String id,
    String? containerExtension,
  }) {
    final leaf = switch (kind) {
      XtreamKind.live => 'live',
      XtreamKind.vod => 'movie',
      XtreamKind.series => 'series',
    };
    final extension = _extension(kind, containerExtension);
    return credentials.server.replace(
      pathSegments: [
        ...credentials.server.pathSegments.where((segment) => segment.isNotEmpty),
        leaf,
        credentials.username,
        credentials.password,
        '$id.$extension',
      ],
    );
  }

  Future<Object?> _get(
    XtreamCredentials credentials,
    Map<String, String> extra,
  ) async {
    final request = http.Request(
      'GET',
      _playerUri(credentials, extra),
    );
    request.followRedirects = false;
    request.maxRedirects = 0;
    request.headers['Accept'] = 'application/json';
    request.headers['User-Agent'] = 'CotasIptv/1.0.0';
    final http.StreamedResponse streamed;
    try {
      streamed = await _http.send(request).timeout(connectTimeout);
    } on TimeoutException {
      throw const _XtreamTransport();
    } on http.ClientException {
      throw const _XtreamTransport();
    }
    if (streamed.statusCode >= 300 && streamed.statusCode < 400) {
      throw const _XtreamPayload();
    }
    if (streamed.statusCode == 401 || streamed.statusCode == 403) {
      throw const XtreamRejectedException();
    }
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw const _XtreamTransport();
    }
    final announced = streamed.contentLength;
    if (announced != null && announced > maxBytes) {
      throw const _XtreamPayload();
    }
    final bytes = <int>[];
    try {
      await for (final chunk in streamed.stream.timeout(receiveTimeout)) {
        if (bytes.length + chunk.length > maxBytes) {
          throw const _XtreamPayload();
        }
        bytes.addAll(chunk);
      }
    } on TimeoutException {
      throw const _XtreamTransport();
    }
    if (bytes.isEmpty) {
      throw const _XtreamPayload();
    }
    try {
      final text = utf8.decode(bytes);
      if (text.length < 64 * 1024) {
        return jsonDecode(text);
      }
      return await Isolate.run(() => jsonDecode(text));
    } on FormatException {
      throw const _XtreamPayload();
    }
  }

  Uri _playerUri(XtreamCredentials credentials, Map<String, String> extra) {
    return credentials.server.replace(
      pathSegments: [
        ...credentials.server.pathSegments.where((segment) => segment.isNotEmpty),
        'player_api.php',
      ],
      queryParameters: {
        'username': credentials.username,
        'password': credentials.password,
        ...extra,
      },
    );
  }

  String _categoryAction(XtreamKind kind) {
    return switch (kind) {
      XtreamKind.live => 'get_live_categories',
      XtreamKind.vod => 'get_vod_categories',
      XtreamKind.series => 'get_series_categories',
    };
  }

  String _listAction(XtreamKind kind) {
    return switch (kind) {
      XtreamKind.live => 'get_live_streams',
      XtreamKind.vod => 'get_vod_streams',
      XtreamKind.series => 'get_series',
    };
  }

  String _extension(XtreamKind kind, String? raw) {
    final value = raw?.trim().toLowerCase().replaceAll('.', '') ?? '';
    if (RegExp(r'^[a-z0-9]{2,5}$').hasMatch(value)) {
      return value;
    }
    return kind == XtreamKind.live ? 'm3u8' : 'mp4';
  }
}

final class XtreamPayloadException implements Exception {
  const XtreamPayloadException();
}

final class XtreamRejectedException implements Exception {
  const XtreamRejectedException();
}

final class _XtreamTransport implements Exception {
  const _XtreamTransport();
}

final class _XtreamPayload implements Exception {
  const _XtreamPayload();
}
