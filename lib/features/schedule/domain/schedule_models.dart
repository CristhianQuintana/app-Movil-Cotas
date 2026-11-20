import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';

enum ProgramAirStatus { upcoming, live, ended }

final class EpgProgramHit {
  const EpgProgramHit({
    required this.programId,
    required this.title,
    required this.channelId,
    required this.channelName,
    this.description,
    this.startAt,
    this.endAt,
    this.startLocal,
    this.endLocal,
    this.status,
    this.statusLabel,
    this.channelIconUrl,
    this.epgChannelId,
  });

  final String programId;
  final String title;
  /// Mismo `id` de `GET .../live/streams` (`streamId` del backend).
  final String channelId;
  final String channelName;
  final String? description;
  final DateTime? startAt;
  final DateTime? endAt;
  final String? startLocal;
  final String? endLocal;
  final ProgramAirStatus? status;
  final String? statusLabel;
  final String? channelIconUrl;
  final String? epgChannelId;

  ProgramAirStatus resolvedStatus([DateTime? now]) {
    if (status != null) {
      return status!;
    }
    return statusAt(now);
  }

  ProgramAirStatus statusAt([DateTime? now]) {
    final at = now ?? DateTime.now().toUtc();
    if (startAt != null && endAt != null) {
      if (at.isBefore(startAt!)) {
        return ProgramAirStatus.upcoming;
      }
      if (at.isBefore(endAt!)) {
        return ProgramAirStatus.live;
      }
      return ProgramAirStatus.ended;
    }
    if (startAt != null && at.isBefore(startAt!)) {
      return ProgramAirStatus.upcoming;
    }
    return ProgramAirStatus.ended;
  }
}

enum ReminderState { scheduled, cancelled, unverifiable }

final class ProgramReminder {
  const ProgramReminder({
    required this.id,
    required this.channelId,
    required this.channelName,
    required this.programTitle,
    required this.leadTime,
    required this.state,
    this.epgProgramId,
    this.startAt,
    this.endAt,
    this.notifyAt,
  });

  final String id;
  final String channelId;
  final String channelName;
  final String programTitle;
  final ReminderLeadTime leadTime;
  final ReminderState state;
  final String? epgProgramId;
  final DateTime? startAt;
  final DateTime? endAt;
  final DateTime? notifyAt;

  ProgramReminder copyWith({
    ReminderLeadTime? leadTime,
    ReminderState? state,
    DateTime? notifyAt,
  }) {
    return ProgramReminder(
      id: id,
      channelId: channelId,
      channelName: channelName,
      programTitle: programTitle,
      leadTime: leadTime ?? this.leadTime,
      state: state ?? this.state,
      epgProgramId: epgProgramId,
      startAt: startAt,
      endAt: endAt,
      notifyAt: notifyAt ?? this.notifyAt,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'channelId': channelId,
    'channelName': channelName,
    'programTitle': programTitle,
    'leadMinutes': leadTime.minutes,
    'state': state.name,
    'epgProgramId': epgProgramId,
    'startAt': startAt?.toUtc().toIso8601String(),
    'endAt': endAt?.toUtc().toIso8601String(),
    'notifyAt': notifyAt?.toUtc().toIso8601String(),
  };

  static ProgramReminder fromJson(Map<String, Object?> json) {
    final lead = (json['leadMinutes'] as num?)?.toInt() ?? 5;
    final stateRaw = '${json['state'] ?? 'scheduled'}';
    return ProgramReminder(
      id: '${json['id'] ?? ''}',
      channelId: '${json['channelId'] ?? ''}',
      channelName: '${json['channelName'] ?? ''}',
      programTitle: '${json['programTitle'] ?? ''}',
      leadTime: ReminderLeadTime.fromMinutes(lead),
      state: ReminderState.values.firstWhere(
        (value) => value.name == stateRaw,
        orElse: () => ReminderState.scheduled,
      ),
      epgProgramId: json['epgProgramId'] as String?,
      startAt: DateTime.tryParse('${json['startAt'] ?? ''}')?.toUtc(),
      endAt: DateTime.tryParse('${json['endAt'] ?? ''}')?.toUtc(),
      notifyAt: DateTime.tryParse('${json['notifyAt'] ?? ''}')?.toUtc(),
    );
  }
}
