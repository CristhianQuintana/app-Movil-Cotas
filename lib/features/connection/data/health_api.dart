import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/features/connection/domain/backend_connection.dart';

/// `ready` solo mira PostgreSQL. No llama a XUI ni abre la base desde el teléfono.
final class HealthApi {
  const HealthApi(this._client);

  final ApiClient _client;

  Future<BackendConnection> check() async {
    try {
      final live = await _client.send(
        method: 'GET',
        path: ApiPaths.live,
        allowRetry: true,
      );
      final body = live.json;
      if (body is! Map || body['status'] != 'ok') {
        return const BackendConnection.apiDown();
      }
    } on AppFailure {
      return const BackendConnection.apiDown();
    }

    try {
      final ready = await _client.send(
        method: 'GET',
        path: ApiPaths.ready,
        allowRetry: true,
      );
      final body = ready.json;
      final checks = body is Map ? body['checks'] : null;
      final database = checks is Map ? checks['database'] : null;
      if (body is Map && body['status'] == 'ok' && database == 'up') {
        return BackendConnection.ready(correlationId: ready.correlationId);
      }
      return BackendConnection.databaseUnknown(
        correlationId: ready.correlationId,
      );
    } on ApiFailure catch (error) {
      if (error.statusCode == 503 && error.code == 'DEPENDENCY_UNAVAILABLE') {
        return BackendConnection.databaseDown(
          correlationId: error.correlationId,
        );
      }
      return BackendConnection.databaseUnknown(
        correlationId: error.correlationId,
      );
    } on AppFailure {
      return const BackendConnection.databaseUnknown();
    }
  }
}
