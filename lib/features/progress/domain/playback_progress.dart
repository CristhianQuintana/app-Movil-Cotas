import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';

final class PlaybackProgressEntry {
  const PlaybackProgressEntry({
    required this.contentKey,
    required this.contentType,
    required this.contentId,
    required this.positionMs,
    required this.durationMs,
    required this.updatedAt,
    this.seriesId,
    this.seasonNumber,
    this.episodeId,
    this.completed = false,
  });

  final String contentKey;
  final String contentType; // vod | episode
  final String contentId;
  final int positionMs;
  final int durationMs;
  final DateTime updatedAt;
  final String? seriesId;
  final int? seasonNumber;
  final String? episodeId;
  final bool completed;

  double get fraction {
    if (durationMs <= 0) {
      return 0;
    }
    return (positionMs / durationMs).clamp(0.0, 1.0);
  }

  WatchStatus get watchStatus {
    if (completed || fraction >= 0.9) {
      return WatchStatus.completed;
    }
    if (positionMs > 15000 && fraction > 0.02) {
      return WatchStatus.inProgress;
    }
    return WatchStatus.notStarted;
  }

  Map<String, Object?> toJson() => {
    'contentKey': contentKey,
    'contentType': contentType,
    'contentId': contentId,
    'positionMs': positionMs,
    'durationMs': durationMs,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'seriesId': seriesId,
    'seasonNumber': seasonNumber,
    'episodeId': episodeId,
    'completed': completed,
  };

  static PlaybackProgressEntry fromJson(Map<String, Object?> json) {
    return PlaybackProgressEntry(
      contentKey: '${json['contentKey'] ?? ''}',
      contentType: '${json['contentType'] ?? 'vod'}',
      contentId: '${json['contentId'] ?? ''}',
      positionMs: (json['positionMs'] as num?)?.toInt() ?? 0,
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      updatedAt:
          DateTime.tryParse('${json['updatedAt'] ?? ''}')?.toUtc() ??
          DateTime.now().toUtc(),
      seriesId: json['seriesId'] as String?,
      seasonNumber: (json['seasonNumber'] as num?)?.toInt(),
      episodeId: json['episodeId'] as String?,
      completed: json['completed'] as bool? ?? false,
    );
  }

  static String keyForVod(String id) => 'vod:$id';
  static String keyForEpisode({
    required String seriesId,
    required int seasonNumber,
    required String episodeId,
  }) => 'episode:$seriesId:$seasonNumber:$episodeId';
}
