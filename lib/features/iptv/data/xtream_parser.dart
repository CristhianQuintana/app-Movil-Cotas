import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';

XtreamHandshake parseXtreamHandshake(Object? json) {
  if (json is! Map) {
    return const XtreamBadResponse();
  }
  final info = json['user_info'];
  if (info is! Map) {
    return const XtreamBadResponse();
  }
  final auth = info['auth'];
  final accepted = auth == 1 || auth == '1' || auth == true;
  final rejected = auth == 0 || auth == '0' || auth == false;
  if (!accepted) {
    if (rejected || auth != null) {
      return const XtreamRejected();
    }
    return const XtreamBadResponse();
  }
  final status = '${info['status'] ?? ''}'.trim().toLowerCase();
  const blocked = {'expired', 'banned', 'disabled', 'suspended'};
  if (blocked.contains(status)) {
    return const XtreamRejected();
  }
  return const XtreamAccepted();
}

List<XtreamCategory> parseXtreamCategories(Object? json) {
  if (json is! List) {
    return const [];
  }
  final items = <XtreamCategory>[];
  for (final row in json) {
    if (row is! Map) {
      continue;
    }
    final id = _id(row['category_id']);
    final name = _text(row['category_name']);
    if (id == null || name == null) {
      continue;
    }
    items.add(XtreamCategory(id: id, name: name));
  }
  return items;
}

List<XtreamEntry> parseXtreamEntries(Object? json, XtreamKind kind) {
  if (json is! List) {
    return const [];
  }
  final items = <XtreamEntry>[];
  for (final row in json) {
    if (row is! Map) {
      continue;
    }
    final id = _id(
      kind == XtreamKind.series ? row['series_id'] : row['stream_id'],
    );
    final name = _text(row['name']);
    if (id == null || name == null) {
      continue;
    }
    items.add(
      XtreamEntry(
        id: id,
        name: name,
        kind: kind,
        categoryId: _id(row['category_id']),
        imageUrl: _text(
          kind == XtreamKind.series ? row['cover'] : row['stream_icon'],
        ),
        backdropUrl: _picture(row['backdrop_path']) ??
            _picture(row['backdrop']) ??
            _picture(row['movie_image']),
        rating: _text(row['rating']),
        containerExtension: _text(row['container_extension']),
      ),
    );
  }
  return items;
}

XtreamSeriesDetail parseXtreamSeries(Object? json) {
  if (json is! Map) {
    return const XtreamSeriesDetail(episodes: []);
  }
  final info = json['info'];
  final episodes = <XtreamEpisode>[];
  final rawEpisodes = json['episodes'];
  if (rawEpisodes is Map) {
    for (final entry in rawEpisodes.entries) {
      final seasonFallback = int.tryParse('${entry.key}');
      final list = entry.value;
      if (list is! List) {
        continue;
      }
      for (final row in list) {
        if (row is! Map) {
          continue;
        }
        final id = _id(row['id']);
        final name = _text(row['title']) ?? _text(row['name']);
        if (id == null || name == null) {
          continue;
        }
        final season = _int(row['season']) ?? seasonFallback ?? 1;
        episodes.add(
          XtreamEpisode(
            id: id,
            name: name,
            seasonNumber: season,
            episodeNumber: _int(row['episode_num']),
            containerExtension: _text(row['container_extension']),
            imageUrl: _text(row['info'] is Map ? (row['info'] as Map)['movie_image'] : null) ??
                _text(row['stream_icon']),
          ),
        );
      }
    }
  }
  episodes.sort((a, b) {
    final season = a.seasonNumber.compareTo(b.seasonNumber);
    if (season != 0) {
      return season;
    }
    return (a.episodeNumber ?? 0).compareTo(b.episodeNumber ?? 0);
  });
  return XtreamSeriesDetail(
    episodes: episodes,
    plot: info is Map ? _text(info['plot']) : null,
    coverUrl: info is Map ? _text(info['cover']) : null,
  );
}

String? _id(Object? value) {
  if (value is int) {
    return '$value';
  }
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  return null;
}

String? _text(Object? value) {
  if (value is! String) {
    return null;
  }
  final text = value.trim();
  return text.isEmpty ? null : text;
}

String? _picture(Object? value) {
  final direct = _text(value);
  if (direct != null) {
    return direct;
  }
  if (value is List) {
    for (final item in value) {
      final text = _text(item);
      if (text != null) {
        return text;
      }
    }
  }
  return null;
}

int? _int(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is String) {
    return int.tryParse(value.trim());
  }
  return null;
}
