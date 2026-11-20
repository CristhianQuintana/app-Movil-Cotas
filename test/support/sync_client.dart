import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Cliente que completa en el mismo turno. `MockClient` se queda esperando
/// un temporizador dentro de `testWidgets`.
final class SyncClient extends http.BaseClient {
  SyncClient(this.handler);

  final http.Response Function(http.Request request) handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final body = request is http.Request
        ? Uint8List.fromList(request.bodyBytes)
        : Uint8List(0);
    final method = request.method;
    final url = request.url;
    final headers = Map<String, String>.from(request.headers);
    final followRedirects = request.followRedirects;
    request.finalize();
    final copy = http.Request(method, url)
      ..followRedirects = followRedirects
      ..headers.addAll(headers);
    if (body.isNotEmpty) {
      copy.bodyBytes = body;
    }
    final response = handler(copy);
    return Future<http.StreamedResponse>.value(
      http.StreamedResponse(
        Stream<List<int>>.fromIterable([response.bodyBytes]),
        response.statusCode,
        headers: response.headers,
        contentLength: response.bodyBytes.length,
        reasonPhrase: response.reasonPhrase,
        isRedirect: response.isRedirect,
      ),
    );
  }
}
