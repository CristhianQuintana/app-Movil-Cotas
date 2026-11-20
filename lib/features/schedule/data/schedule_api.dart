import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/core/parsing/flexible_parsers.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:appcotasiptv/features/schedule/domain/schedule_models.dart';

final class ScheduleApi {
  ScheduleApi(this._client);

  final ApiClient _client;

  /// `GET /api/v1/catalog/live/epg/search?q=&page=&limit=`
  Future<List<EpgProgramHit>> searchPrograms(
    String query, {
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.liveEpgSearch,
      authenticated: true,
      query: {
        'q': query.trim(),
        'page': '$page',
        // Primera página compacta: menos trabajo en backend / respuesta más rápida.
        'limit': '${limit.clamp(1, 50)}',
      },
      // Un reintento duplica la espera percibida en búsquedas lentas.
      allowRetry: false,
      // El scan EPG a menudo no envía headers hasta terminar; el connectTimeout
      // global (8s) cortaba antes y mostraba "no respondió a tiempo".
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 60),
    );
    final json = response.json;
    final items = json is Map ? json['items'] : json;
    if (items is! List) {
      throw const MalformedResponseFailure();
    }
    final hits = <EpgProgramHit>[];
    for (final raw in items) {
      if (raw is! Map) {
        continue;
      }
      final hit = _parseHit(raw);
      if (hit != null) {
        hits.add(hit);
      }
    }
    return hits;
  }

  Future<List<ProgramReminder>> listReminders() async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.reminders,
      authenticated: true,
      allowRetry: true,
    );
    final json = response.json;
    final items = json is Map ? json['items'] : json;
    if (items is! List) {
      throw const MalformedResponseFailure();
    }
    return items
        .whereType<Map>()
        .map(
          (item) => ProgramReminder.fromJson(
            item.map((k, v) => MapEntry('$k', v)),
          ),
        )
        .toList(growable: false);
  }

  Future<ProgramReminder> createReminder({
    required String channelId,
    required String channelName,
    required String programTitle,
    required ReminderLeadTime leadTime,
    String? epgProgramId,
    DateTime? startAt,
    DateTime? endAt,
  }) async {
    final response = await _client.send(
      method: 'POST',
      path: ApiPaths.reminders,
      authenticated: true,
      jsonBody: {
        'channelId': channelId,
        'channelName': channelName,
        'programTitle': programTitle,
        'leadMinutes': leadTime.minutes,
        'epgProgramId': epgProgramId,
        'startAt': startAt?.toUtc().toIso8601String(),
        'endAt': endAt?.toUtc().toIso8601String(),
      },
    );
    final json = response.json;
    if (json is Map) {
      return ProgramReminder.fromJson(json.map((k, v) => MapEntry('$k', v)));
    }
    throw const MalformedResponseFailure();
  }

  Future<ProgramReminder> updateReminder({
    required String id,
    required ReminderLeadTime leadTime,
  }) async {
    final response = await _client.send(
      method: 'PATCH',
      path: ApiPaths.reminder(id),
      authenticated: true,
      jsonBody: {'leadMinutes': leadTime.minutes},
    );
    final json = response.json;
    if (json is Map) {
      return ProgramReminder.fromJson(json.map((k, v) => MapEntry('$k', v)));
    }
    throw const MalformedResponseFailure();
  }

  Future<void> cancelReminder(String id) async {
    await _client.send(
      method: 'DELETE',
      path: ApiPaths.reminder(id),
      authenticated: true,
    );
  }

  EpgProgramHit? _parseHit(Map<dynamic, dynamic> raw) {
    final title = FlexibleParsers.string(
      raw['title'] ?? raw['name'] ?? raw['programTitle'],
    );
    final channelId = FlexibleParsers.string(
          raw['streamId'] ?? raw['channelId'],
        ) ??
        (raw['streamId'] is num
            ? '${raw['streamId']}'
            : raw['channelId'] is num
            ? '${raw['channelId']}'
            : null);
    final channelName = FlexibleParsers.string(
          raw['channelName'] ?? raw['channel'],
        ) ??
        '';
    final programId = FlexibleParsers.string(
          raw['programId'] ?? raw['id'] ?? raw['epgId'],
        ) ??
        (raw['programId'] is num
            ? '${raw['programId']}'
            : raw['id'] is num
            ? '${raw['id']}'
            : title);
    if (title == null ||
        title.isEmpty ||
        channelId == null ||
        channelId.isEmpty ||
        programId == null ||
        programId.isEmpty) {
      return null;
    }
    final statusRaw = '${raw['status'] ?? ''}'.toLowerCase();
    ProgramAirStatus? status;
    switch (statusRaw) {
      case 'live':
        status = ProgramAirStatus.live;
      case 'upcoming':
        status = ProgramAirStatus.upcoming;
      case 'ended':
        status = ProgramAirStatus.ended;
      default:
        status = null;
    }
    return EpgProgramHit(
      programId: programId,
      title: title,
      channelId: channelId,
      channelName: channelName.isEmpty ? 'Canal' : channelName,
      description: FlexibleParsers.string(raw['description']),
      startAt: FlexibleParsers.date(
        raw['startAt'] ?? raw['start'] ?? raw['start_time'],
      ),
      endAt: FlexibleParsers.date(
        raw['endAt'] ?? raw['end'] ?? raw['end_time'],
      ),
      startLocal: FlexibleParsers.string(raw['startLocal']),
      endLocal: FlexibleParsers.string(raw['endLocal']),
      status: status,
      statusLabel: FlexibleParsers.string(raw['statusLabel']),
      channelIconUrl: FlexibleParsers.string(raw['channelIconUrl']),
      epgChannelId: FlexibleParsers.string(raw['epgChannelId']) ??
          (raw['epgChannelId'] is num ? '${raw['epgChannelId']}' : null),
    );
  }
}
