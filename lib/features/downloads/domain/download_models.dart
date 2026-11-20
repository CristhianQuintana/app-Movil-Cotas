import 'dart:convert';

enum DownloadPhase { pending, running, paused, completed, failed, cancelled }

extension DownloadPhaseActivity on DownloadPhase {
  bool get isTransfer =>
      this == DownloadPhase.pending || this == DownloadPhase.running;
}

/// Película guardada en el dispositivo. No incluye URL ni credenciales.
final class DownloadRecord {
  const DownloadRecord({
    required this.accountUserId,
    required this.mode,
    required this.contentId,
    required this.title,
    required this.relativePath,
    required this.bytes,
    required this.phase,
    this.totalBytes,
    this.posterUrl,
    this.backdropUrl,
  });

  final String accountUserId;
  final String mode;
  final String contentId;
  final String title;
  final String relativePath;
  final int bytes;
  final int? totalBytes;
  final DownloadPhase phase;
  final String? posterUrl;
  final String? backdropUrl;

  String get key => '$accountUserId|$mode|$contentId';

  double? get progress {
    final total = totalBytes;
    if (total == null || total <= 0) {
      return null;
    }
    return (bytes / total).clamp(0, 1);
  }

  DownloadRecord copyWith({
    int? bytes,
    int? totalBytes,
    DownloadPhase? phase,
    bool clearTotal = false,
    String? posterUrl,
    String? backdropUrl,
  }) {
    return DownloadRecord(
      accountUserId: accountUserId,
      mode: mode,
      contentId: contentId,
      title: title,
      relativePath: relativePath,
      bytes: bytes ?? this.bytes,
      totalBytes: clearTotal ? null : totalBytes ?? this.totalBytes,
      phase: phase ?? this.phase,
      posterUrl: posterUrl ?? this.posterUrl,
      backdropUrl: backdropUrl ?? this.backdropUrl,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'accountUserId': accountUserId,
      'mode': mode,
      'contentId': contentId,
      'title': title,
      'relativePath': relativePath,
      'bytes': bytes,
      'totalBytes': totalBytes,
      'phase': phase.name,
      'posterUrl': posterUrl,
      'backdropUrl': backdropUrl,
    };
  }

  static DownloadRecord? fromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final accountUserId = raw['accountUserId'];
    final mode = raw['mode'];
    final contentId = raw['contentId'];
    final title = raw['title'];
    final relativePath = raw['relativePath'];
    final bytes = raw['bytes'];
    final phaseName = raw['phase'];
    if (accountUserId is! String ||
        mode is! String ||
        contentId is! String ||
        title is! String ||
        relativePath is! String ||
        bytes is! int ||
        phaseName is! String) {
      return null;
    }
    final phase = DownloadPhase.values.where((item) => item.name == phaseName);
    if (phase.isEmpty) {
      return null;
    }
    final total = raw['totalBytes'];
    return DownloadRecord(
      accountUserId: accountUserId,
      mode: mode,
      contentId: contentId,
      title: title,
      relativePath: relativePath,
      bytes: bytes,
      totalBytes: total is int ? total : null,
      phase: phase.first,
      posterUrl: raw['posterUrl'] is String ? raw['posterUrl'] as String : null,
      backdropUrl: raw['backdropUrl'] is String ? raw['backdropUrl'] as String : null,
    );
  }
}

final class DownloadTarget {
  const DownloadTarget({
    required this.uri,
    required this.extension,
    this.headers = const {},
  });

  final Uri uri;
  final String extension;
  final Map<String, String> headers;
}

const downloadableExtensions = {'mp4', 'mkv', 'avi', 'mov', 'm4v', 'webm'};

bool isDownloadableExtension(String? raw) {
  final value = raw?.trim().toLowerCase().replaceAll('.', '') ?? '';
  return downloadableExtensions.contains(value);
}

bool looksLikePlaylist(List<int> bytes) {
  if (bytes.isEmpty) {
    return false;
  }
  final sample = utf8.decode(bytes.take(32).toList(), allowMalformed: true);
  return sample.trimLeft().startsWith('#EXTM3U');
}

String downloadRelativePath({
  required String accountUserId,
  required String mode,
  required String contentId,
  required String extension,
}) {
  return '${_segment(accountUserId)}/${_segment(mode)}/${_segment(contentId)}.${extension.toLowerCase()}';
}

String _segment(String raw) {
  final cleaned = raw.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
  final prefix = cleaned.length > 24 ? cleaned.substring(0, 24) : cleaned;
  var hash = 0x811c9dc5;
  for (final unit in utf8.encode(raw)) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  final suffix = hash.toRadixString(16);
  if (prefix.isEmpty) {
    return suffix;
  }
  return '${prefix}_$suffix';
}
