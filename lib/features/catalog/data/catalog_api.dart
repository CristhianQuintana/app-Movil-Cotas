import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/core/network/media_url_rewrite.dart';
import 'package:appcotasiptv/core/parsing/flexible_parsers.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';

final class CatalogApi {
  const CatalogApi(this._client);

  final ApiClient _client;

  Future<CatalogPage<CatalogCategory>> liveCategories(CatalogQuery query) {
    return _categories(ApiPaths.liveCategories, query);
  }

  Future<CatalogPage<CatalogItem>> liveStreams(CatalogQuery query) {
    return _items(
      ApiPaths.liveStreams,
      query,
      CatalogSection.live,
      imageKey: 'iconUrl',
    );
  }

  Future<CatalogPage<CatalogCategory>> vodCategories(CatalogQuery query) {
    return _categories(ApiPaths.vodCategories, query);
  }

  Future<CatalogPage<CatalogItem>> vodStreams(CatalogQuery query) {
    return _items(
      ApiPaths.vodStreams,
      query,
      CatalogSection.vod,
      imageKey: 'iconUrl',
    );
  }

  Future<CatalogPage<CatalogCategory>> seriesCategories(CatalogQuery query) {
    return _categories(ApiPaths.seriesCategories, query);
  }

  Future<CatalogPage<CatalogItem>> series(CatalogQuery query) {
    return _items(
      ApiPaths.series,
      query,
      CatalogSection.series,
      imageKey: 'posterUrl',
    );
  }

  Future<ContentDetails> vodDetails(String streamId) async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.vodStream(streamId),
      authenticated: true,
      allowRetry: true,
    );
    return _parseDetails(response.json, CatalogSection.vod);
  }

  Future<ContentDetails> seriesDetails(String seriesId) async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.seriesDetails(seriesId),
      authenticated: true,
      allowRetry: true,
    );
    return _parseDetails(response.json, CatalogSection.series);
  }

  Future<ChannelEpgGuide> liveStreamEpg(
    String streamId, {
    int limit = 24,
  }) async {
    final safeLimit = limit.clamp(1, 50);
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.liveStreamEpg(streamId),
      query: {'limit': '$safeLimit'},
      authenticated: true,
      allowRetry: true,
    );
    return _parseChannelEpg(response.json);
  }

  Future<LiveEpgBatch> liveEpgBatch(
    List<String> streamIds, {
    int limit = 8,
  }) async {
    final ids = streamIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .take(20)
        .toList(growable: false);
    if (ids.isEmpty) {
      throw const MalformedResponseFailure();
    }
    final safeLimit = limit.clamp(1, 50);
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.liveEpgBatch,
      query: {'streamIds': ids.join(','), 'limit': '$safeLimit'},
      authenticated: true,
      allowRetry: true,
    );
    return _parseEpgBatch(response.json);
  }

  Future<CatalogPage<CatalogCategory>> _categories(
    String path,
    CatalogQuery query,
  ) async {
    final response = await _client.send(
      method: 'GET',
      path: path,
      query: query.toQuery(),
      authenticated: true,
      allowRetry: true,
    );
    return _parsePage(response.json, _parseCategory);
  }

  Future<CatalogPage<CatalogItem>> _items(
    String path,
    CatalogQuery query,
    CatalogSection section, {
    required String imageKey,
  }) async {
    final response = await _client.send(
      method: 'GET',
      path: path,
      query: query.toQuery(),
      authenticated: true,
      allowRetry: true,
    );
    return _parsePage(
      response.json,
      (raw) => _parseItem(raw, section, imageKey),
    );
  }

  CatalogPage<T> _parsePage<T>(
    Object? json,
    T? Function(Map<Object?, Object?>) parseItem,
  ) {
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    final page = FlexibleParsers.integer(json['page']);
    final limit = FlexibleParsers.integer(json['limit']);
    final total = FlexibleParsers.integer(json['total']);
    final totalPages = FlexibleParsers.integer(
      json['totalPages'] ?? json['total_pages'],
    );
    final itemsRaw = json['items'];
    if (page == null ||
        limit == null ||
        total == null ||
        totalPages == null ||
        itemsRaw is! List ||
        page < 1 ||
        limit < 1 ||
        total < 0 ||
        totalPages < 0) {
      throw const MalformedResponseFailure();
    }
    final items = <T>[];
    for (final entry in itemsRaw) {
      if (entry is! Map) {
        continue;
      }
      try {
        final parsed = parseItem(Map<Object?, Object?>.from(entry));
        if (parsed != null) {
          items.add(parsed);
        }
      } on Object {
        // Un ítem malformado no tumba toda la página (p. ej. canales).
      }
    }
    return CatalogPage(
      page: page,
      limit: limit,
      total: total,
      totalPages: totalPages,
      items: items,
    );
  }

  CatalogCategory? _parseCategory(Map<Object?, Object?> raw) {
    final id = _asId(raw['id'] ?? raw['categoryId']);
    final name = FlexibleParsers.string(raw['name']);
    if (id == null ||
        id.isEmpty ||
        id.length > 64 ||
        name == null ||
        name.isEmpty ||
        name.length > 200) {
      return null;
    }
    final parentId = _asId(raw['parentId'] ?? raw['parent_id']);
    return CatalogCategory(id: id, name: name, parentId: parentId);
  }

  String? _firstImage(Map<Object?, Object?> raw, List<String> keys) {
    final seen = <String>{};
    for (final key in keys) {
      if (!seen.add(key)) {
        continue;
      }
      final value = FlexibleParsers.string(raw[key]);
      if (value != null) {
        return value;
      }
    }
    return null;
  }

  CatalogItem? _parseItem(
    Map<Object?, Object?> raw,
    CatalogSection section,
    String imageKey,
  ) {
    final id = _asId(raw['id'] ?? raw['streamId'] ?? raw['seriesId']);
    final name = FlexibleParsers.string(raw['name'] ?? raw['title']);
    if (id == null ||
        id.isEmpty ||
        id.length > 64 ||
        name == null ||
        name.isEmpty ||
        name.length > 300) {
      return null;
    }
    final categoryId = _asId(
      raw['categoryId'] ?? raw['category_id'] ?? raw['category'],
    );
    final image = _firstImage(raw, [
      'posterUrl',
      'poster_url',
      'cover',
      'movie_image',
      imageKey,
      'iconUrl',
      'streamIcon',
      'stream_icon',
    ]);
    final rating =
        FlexibleParsers.string(raw['rating']) ??
        (raw['rating'] is num ? '${raw['rating']}' : null);
    final year =
        FlexibleParsers.string(raw['year']) ??
        (raw['year'] is num ? '${raw['year']}' : null);
    final addedAt = FlexibleParsers.date(
      FlexibleParsers.first(Map<dynamic, dynamic>.from(raw), const [
        'addedAt',
        'added_at',
        'added',
        'createdAt',
        'created_at',
        'publishedAt',
        'published_at',
      ]),
    );
    return CatalogItem(
      id: id,
      name: name,
      section: section,
      categoryId: categoryId,
      imageUrl: MediaUrlRewrite.rewrite(image),
      rating: rating,
      year: year,
      addedAt: addedAt,
    );
  }

  /// `GET /api/v1/catalog/announcements` → novedades recientes.
  Future<List<CatalogAnnouncement>> fetchAnnouncements({
    int page = 1,
    int limit = 40,
  }) async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.catalogAnnouncements,
      authenticated: true,
      allowRetry: true,
      query: {'page': '$page', 'limit': '$limit'},
    );
    final json = response.json;
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    final rawItems = json['items'] ?? json['data'];
    if (rawItems is! List) {
      return const [];
    }
    final items = <CatalogAnnouncement>[];
    for (final entry in rawItems) {
      if (entry is! Map) {
        continue;
      }
      final map = entry.map((key, value) => MapEntry('$key', value));
      final contentId =
          FlexibleParsers.string(
            FlexibleParsers.first(map, const ['contentId', 'content_id']),
          ) ??
          '';
      final createdAt = FlexibleParsers.date(
        FlexibleParsers.first(map, const ['createdAt', 'created_at']),
      );
      if (contentId.isEmpty || createdAt == null) {
        continue;
      }
      items.add(
        CatalogAnnouncement(
          contentId: contentId,
          title: FlexibleParsers.string(map['title']),
          kind: FlexibleParsers.string(map['kind']),
          type: FlexibleParsers.string(map['type']),
          posterUrl: MediaUrlRewrite.rewrite(
            FlexibleParsers.string(
              FlexibleParsers.first(map, const ['posterUrl', 'poster_url']),
            ),
          ),
          backdropUrl: MediaUrlRewrite.rewrite(
            FlexibleParsers.string(
              FlexibleParsers.first(map, const ['backdropUrl', 'backdrop_url']),
            ),
          ),
          createdAt: createdAt,
        ),
      );
    }
    return items;
  }

  /// Página incremental de anuncios. Los cursores son opacos y se reenvían tal cual.
  Future<CatalogAnnouncementPage> fetchAnnouncementPage({
    String? since,
    String? cursor,
    int limit = 100,
  }) async {
    final query = <String, String>{'limit': '${limit.clamp(1, 100)}'};
    if (since != null) {
      query['since'] = since;
    }
    if (cursor != null) {
      query['cursor'] = cursor;
    }
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.catalogAnnouncements,
      authenticated: true,
      allowRetry: true,
      query: query,
    );
    final json = response.json;
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const MalformedResponseFailure();
    }
    final items = <CatalogAnnouncement>[];
    for (final entry in rawItems) {
      if (entry is! Map) {
        throw const MalformedResponseFailure();
      }
      final map = entry.map((key, value) => MapEntry('$key', value));
      final id = FlexibleParsers.string(map['id'])?.trim() ?? '';
      final contentId =
          FlexibleParsers.string(
            FlexibleParsers.first(map, const ['contentId', 'content_id']),
          )?.trim() ??
          '';
      final createdAt = FlexibleParsers.date(
        FlexibleParsers.first(map, const ['createdAt', 'created_at']),
      );
      final detectedAt = FlexibleParsers.date(
        FlexibleParsers.first(map, const ['detectedAt', 'detected_at']),
      );
      if (id.isEmpty || contentId.isEmpty || createdAt == null) {
        throw const MalformedResponseFailure();
      }
      items.add(
        CatalogAnnouncement(
          id: id,
          contentId: contentId,
          createdAt: createdAt,
          title: FlexibleParsers.string(map['title']),
          kind: FlexibleParsers.string(map['kind']),
          type: FlexibleParsers.string(map['type']),
          posterUrl: MediaUrlRewrite.rewrite(
            FlexibleParsers.string(
              FlexibleParsers.first(map, const ['posterUrl', 'poster_url']),
            ),
          ),
          backdropUrl: MediaUrlRewrite.rewrite(
            FlexibleParsers.string(
              FlexibleParsers.first(map, const ['backdropUrl', 'backdrop_url']),
            ),
          ),
          description: FlexibleParsers.string(map['description']),
          detectedAt: detectedAt,
          publishedAt: FlexibleParsers.date(
            FlexibleParsers.first(map, const ['publishedAt', 'published_at']),
          ),
          seriesId: FlexibleParsers.string(
            FlexibleParsers.first(map, const ['seriesId', 'series_id']),
          ),
          seasonNumber: _announcementInt(
            FlexibleParsers.first(map, const ['seasonNumber', 'season_number']),
          ),
          episodeNumber: _announcementInt(
            FlexibleParsers.first(map, const [
              'episodeNumber',
              'episode_number',
            ]),
          ),
          available: map['available'] as bool? ?? true,
          detailPath: FlexibleParsers.string(
            FlexibleParsers.first(map, const ['detailPath', 'detail_path']),
          ),
        ),
      );
    }
    return CatalogAnnouncementPage(
      items: items,
      hasMore: json['hasMore'] as bool? ?? false,
      nextCursor: json['nextCursor'] is String
          ? json['nextCursor'] as String
          : null,
      syncCursor: json['syncCursor'] is String
          ? json['syncCursor'] as String
          : null,
    );
  }

  int? _announcementInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return value is String ? int.tryParse(value) : null;
  }

  String? _asId(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is int) {
      return '$value';
    }
    if (value is num) {
      return '${value.toInt()}';
    }
    return FlexibleParsers.string('$value');
  }

  ContentDetails _parseDetails(Object? json, CatalogSection section) {
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    final raw = Map<Object?, Object?>.from(json);
    final id = _asId(raw['id'] ?? raw['streamId'] ?? raw['seriesId']);
    final name = FlexibleParsers.string(raw['name'] ?? raw['title']);
    if (id == null ||
        id.isEmpty ||
        name == null ||
        name.isEmpty ||
        name.length > 300) {
      throw const MalformedResponseFailure();
    }
    final poster = FlexibleParsers.string(raw['posterUrl'] ?? raw['iconUrl']);
    final backdrop = FlexibleParsers.string(raw['backdropUrl']);

    final seasons = <ContentSeason>[];
    final seasonsRaw = raw['seasons'];
    if (seasonsRaw != null) {
      if (seasonsRaw is! List) {
        throw const MalformedResponseFailure();
      }
      for (final entry in seasonsRaw) {
        seasons.add(_parseContentSeason(entry));
      }
    }

    final episodes = <ContentEpisode>[];
    final episodesRaw = raw['episodes'];
    if (episodesRaw != null) {
      if (episodesRaw is! List) {
        throw const MalformedResponseFailure();
      }
      for (final entry in episodesRaw) {
        episodes.add(_parseContentEpisode(entry));
      }
    }

    return ContentDetails(
      id: id,
      name: name,
      section: section,
      posterUrl: MediaUrlRewrite.rewrite(poster),
      // Nunca reutilizar el póster como fondo.
      backdropUrl: MediaUrlRewrite.rewrite(backdrop),
      plot: FlexibleParsers.string(raw['plot']),
      year:
          FlexibleParsers.string(raw['year']) ??
          (raw['year'] is num ? '${raw['year']}' : null),
      rating:
          FlexibleParsers.string(raw['rating']) ??
          (raw['rating'] is num ? '${raw['rating']}' : null),
      duration: FlexibleParsers.string(raw['duration']),
      genre: FlexibleParsers.string(raw['genre']),
      cast: FlexibleParsers.string(raw['cast']),
      director: FlexibleParsers.string(raw['director']),
      seasons: seasons,
      episodes: episodes,
    );
  }

  ContentSeason _parseContentSeason(Object? raw) {
    if (raw is! Map) {
      throw const MalformedResponseFailure();
    }
    final number = _asInt(raw['number']);
    final name = raw['name'];
    final episodeCount = _asInt(raw['episodeCount']);
    final posterUrl = raw['posterUrl'];
    if (number == null ||
        number < 0 ||
        name is! String ||
        name.isEmpty ||
        episodeCount == null ||
        episodeCount < 0) {
      throw const MalformedResponseFailure();
    }
    if (posterUrl != null && posterUrl is! String) {
      throw const MalformedResponseFailure();
    }
    return ContentSeason(
      number: number,
      name: name,
      episodeCount: episodeCount,
      posterUrl: MediaUrlRewrite.rewrite(posterUrl as String?),
    );
  }

  ContentEpisode _parseContentEpisode(Object? raw) {
    if (raw is! Map) {
      throw const MalformedResponseFailure();
    }
    final id = _asId(raw['id']);
    final seasonNumber = _asInt(raw['seasonNumber']);
    final name = raw['name'];
    final episodeNumber = raw['episodeNumber'] == null
        ? null
        : _asInt(raw['episodeNumber']);
    final plot = raw['plot'];
    final duration = raw['duration'];
    final posterUrl = raw['posterUrl'];
    if (id == null || seasonNumber == null || name is! String || name.isEmpty) {
      throw const MalformedResponseFailure();
    }
    if (raw['episodeNumber'] != null && episodeNumber == null) {
      throw const MalformedResponseFailure();
    }
    for (final value in [plot, duration, posterUrl]) {
      if (value != null && value is! String) {
        throw const MalformedResponseFailure();
      }
    }
    return ContentEpisode(
      id: id,
      seasonNumber: seasonNumber,
      name: name,
      episodeNumber: episodeNumber,
      plot: plot as String?,
      duration: duration as String?,
      posterUrl: MediaUrlRewrite.rewrite(posterUrl as String?),
    );
  }

  ChannelEpgGuide _parseChannelEpg(Object? json) {
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    final raw = Map<Object?, Object?>.from(json);
    final streamId = _asId(raw['streamId']);
    final generatedAt = _asDateTime(raw['generatedAt']);
    if (streamId == null || generatedAt == null) {
      throw const MalformedResponseFailure();
    }
    final itemsRaw = raw['items'];
    if (itemsRaw is! List) {
      throw const MalformedResponseFailure();
    }
    final items = <EpgProgram>[];
    for (final entry in itemsRaw) {
      items.add(_parseEpgProgram(entry));
    }
    return ChannelEpgGuide(
      streamId: streamId,
      generatedAt: generatedAt,
      now: raw['now'] == null ? null : _parseEpgProgram(raw['now']),
      next: raw['next'] == null ? null : _parseEpgProgram(raw['next']),
      items: items,
    );
  }

  LiveEpgBatch _parseEpgBatch(Object? json) {
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    final raw = Map<Object?, Object?>.from(json);
    final generatedAt = _asDateTime(raw['generatedAt']);
    final channelsRaw = raw['channels'];
    if (generatedAt == null || channelsRaw is! List) {
      throw const MalformedResponseFailure();
    }
    final channels = <ChannelEpgGuide>[];
    for (final entry in channelsRaw) {
      channels.add(_parseChannelEpg(entry));
    }
    return LiveEpgBatch(generatedAt: generatedAt, channels: channels);
  }

  EpgProgram _parseEpgProgram(Object? raw) {
    if (raw is! Map) {
      throw const MalformedResponseFailure();
    }
    final map = Map<Object?, Object?>.from(raw);
    final id = _asId(map['id']);
    final title = map['title'];
    if (id == null || title is! String || title.isEmpty) {
      throw const MalformedResponseFailure();
    }
    for (final key in ['description', 'start', 'end', 'startAt', 'endAt']) {
      final value = map[key];
      if (value != null && value is! String) {
        throw const MalformedResponseFailure();
      }
    }
    return EpgProgram(
      id: id,
      title: title,
      description: map['description'] as String?,
      start: map['start'] as String?,
      end: map['end'] as String?,
      startAt: _asDateTime(map['startAt']),
      endAt: _asDateTime(map['endAt']),
    );
  }

  DateTime? _asDateTime(Object? value) => FlexibleParsers.date(value);

  int? _asInt(Object? value) => FlexibleParsers.integer(value);
}
