enum InboxNotificationKind { planExpiry, reminder, announcement, update, other }

final class InboxNotification {
  const InboxNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.kind,
    this.read = false,
    this.eventAt,
    this.channelName,
    this.programTitle,
    this.ownerId,
    this.announcementType,
    this.contentId,
    this.posterUrl,
    this.backdropUrl,
    this.publishedAt,
    this.seriesId,
    this.seasonNumber,
    this.episodeNumber,
    this.available = true,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final InboxNotificationKind kind;
  final bool read;

  /// Inicio del programa (recordatorios).
  final DateTime? eventAt;
  final String? channelName;
  final String? programTitle;
  final String? ownerId;
  final String? announcementType;
  final String? contentId;
  final String? posterUrl;
  final String? backdropUrl;
  final DateTime? publishedAt;
  final String? seriesId;
  final int? seasonNumber;
  final int? episodeNumber;
  final bool available;

  InboxNotification copyWith({
    bool? read,
    DateTime? eventAt,
    String? channelName,
    String? programTitle,
    String? title,
    String? body,
    String? ownerId,
    String? announcementType,
    String? contentId,
    String? posterUrl,
    String? backdropUrl,
    DateTime? publishedAt,
    String? seriesId,
    int? seasonNumber,
    int? episodeNumber,
    bool? available,
  }) {
    return InboxNotification(
      id: id,
      title: title ?? this.title,
      body: body ?? this.body,
      createdAt: createdAt,
      kind: kind,
      read: read ?? this.read,
      eventAt: eventAt ?? this.eventAt,
      channelName: channelName ?? this.channelName,
      programTitle: programTitle ?? this.programTitle,
      ownerId: ownerId ?? this.ownerId,
      announcementType: announcementType ?? this.announcementType,
      contentId: contentId ?? this.contentId,
      posterUrl: posterUrl ?? this.posterUrl,
      backdropUrl: backdropUrl ?? this.backdropUrl,
      publishedAt: publishedAt ?? this.publishedAt,
      seriesId: seriesId ?? this.seriesId,
      seasonNumber: seasonNumber ?? this.seasonNumber,
      episodeNumber: episodeNumber ?? this.episodeNumber,
      available: available ?? this.available,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'kind': kind.name,
    'read': read,
    'eventAt': eventAt?.toUtc().toIso8601String(),
    'channelName': channelName,
    'programTitle': programTitle,
    'ownerId': ownerId,
    'announcementType': announcementType,
    'contentId': contentId,
    'posterUrl': posterUrl,
    'backdropUrl': backdropUrl,
    'publishedAt': publishedAt?.toUtc().toIso8601String(),
    'seriesId': seriesId,
    'seasonNumber': seasonNumber,
    'episodeNumber': episodeNumber,
    'available': available,
  };

  static InboxNotification fromJson(Map<String, Object?> json) {
    final kindRaw = '${json['kind'] ?? 'other'}';
    final eventRaw = json['eventAt'];
    final publishedRaw = json['publishedAt'];
    return InboxNotification(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      body: '${json['body'] ?? ''}',
      createdAt:
          DateTime.tryParse('${json['createdAt'] ?? ''}')?.toUtc() ??
          DateTime.now().toUtc(),
      kind: InboxNotificationKind.values.firstWhere(
        (value) => value.name == kindRaw,
        orElse: () => InboxNotificationKind.other,
      ),
      read: json['read'] as bool? ?? false,
      eventAt: eventRaw is String ? DateTime.tryParse(eventRaw)?.toUtc() : null,
      channelName: json['channelName'] is String
          ? json['channelName'] as String
          : null,
      programTitle: json['programTitle'] is String
          ? json['programTitle'] as String
          : null,
      ownerId: json['ownerId'] is String ? json['ownerId'] as String : null,
      announcementType: json['announcementType'] is String
          ? json['announcementType'] as String
          : null,
      contentId: json['contentId'] is String
          ? json['contentId'] as String
          : null,
      posterUrl: json['posterUrl'] is String
          ? json['posterUrl'] as String
          : null,
      backdropUrl: json['backdropUrl'] is String
          ? json['backdropUrl'] as String
          : null,
      publishedAt: publishedRaw is String
          ? DateTime.tryParse(publishedRaw)?.toUtc()
          : null,
      seriesId: json['seriesId'] is String ? json['seriesId'] as String : null,
      seasonNumber: json['seasonNumber'] is int
          ? json['seasonNumber'] as int
          : null,
      episodeNumber: json['episodeNumber'] is int
          ? json['episodeNumber'] as int
          : null,
      available: json['available'] as bool? ?? true,
    );
  }
}
