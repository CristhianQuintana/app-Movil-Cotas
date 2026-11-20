import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/features/progress/domain/playback_progress.dart';

final class ProgressApi {
  ProgressApi(this._client);

  final ApiClient _client;

  Future<List<PlaybackProgressEntry>> list() async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.playbackProgress,
      authenticated: true,
    );
    final json = response.json;
    if (json is Map && json['items'] is List) {
      return _parseList(json['items'] as List);
    }
    if (json is List) {
      return _parseList(json);
    }
    throw const MalformedResponseFailure();
  }

  Future<PlaybackProgressEntry> upsert(PlaybackProgressEntry entry) async {
    final response = await _client.send(
      method: 'PUT',
      path: ApiPaths.playbackProgressItem(
        Uri.encodeComponent(entry.contentKey),
      ),
      authenticated: true,
      jsonBody: entry.toJson(),
    );
    final json = response.json;
    if (json is Map) {
      return PlaybackProgressEntry.fromJson(
        json.map((k, v) => MapEntry('$k', v)),
      );
    }
    return entry;
  }

  List<PlaybackProgressEntry> _parseList(List<dynamic> items) {
    final result = <PlaybackProgressEntry>[];
    for (final item in items) {
      if (item is Map) {
        result.add(
          PlaybackProgressEntry.fromJson(
            item.map((k, v) => MapEntry('$k', v)),
          ),
        );
      }
    }
    return result;
  }
}
