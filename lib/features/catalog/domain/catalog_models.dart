enum CatalogSection { live, vod, series }

/// Pestañas de la app. Home mezcla contenido; el resto filtra por sección.
enum BrowseTab { home, search, movies, series, channels, reminders }

final class CatalogCategory {
  const CatalogCategory({required this.id, required this.name, this.parentId});

  final String id;
  final String name;
  final String? parentId;
}

final class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.name,
    required this.section,
    this.categoryId,
    this.imageUrl,
    this.rating,
    this.year,
    this.addedAt,
    this.isNew = false,
  });

  final String id;
  final String name;
  final CatalogSection section;
  final String? categoryId;
  final String? imageUrl;
  final String? rating;
  final String? year;

  /// Momento en que el título se consideró “nuevo” (servidor o detección local).
  final DateTime? addedAt;

  /// Badge NUEVO activo (ventana de 24 h).
  final bool isNew;

  bool get hasPoster {
    final url = imageUrl?.trim();
    return url != null && url.isNotEmpty;
  }

  CatalogItem copyWith({
    String? id,
    String? name,
    CatalogSection? section,
    String? categoryId,
    String? imageUrl,
    String? rating,
    String? year,
    DateTime? addedAt,
    bool? isNew,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      name: name ?? this.name,
      section: section ?? this.section,
      categoryId: categoryId ?? this.categoryId,
      imageUrl: imageUrl ?? this.imageUrl,
      rating: rating ?? this.rating,
      year: year ?? this.year,
      addedAt: addedAt ?? this.addedAt,
      isNew: isNew ?? this.isNew,
    );
  }
}

final class CatalogPage<T> {
  const CatalogPage({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
    required this.items,
  });

  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final List<T> items;

  bool get hasMore => page < totalPages;
}

final class CatalogQuery {
  const CatalogQuery({
    this.page = 1,
    this.limit = 40,
    this.categoryId,
    this.search,
  });

  final int page;
  final int limit;
  final String? categoryId;
  final String? search;

  Map<String, String> toQuery() {
    final map = <String, String>{'page': '$page', 'limit': '$limit'};
    final category = categoryId?.trim();
    if (category != null && category.isNotEmpty) {
      map['categoryId'] = category;
    }
    final term = search?.trim();
    if (term != null && term.isNotEmpty) {
      map['search'] = term;
    }
    return map;
  }
}

final class HomeRail {
  const HomeRail({
    required this.id,
    required this.title,
    required this.section,
    required this.items,
  });

  final String id;
  final String title;
  final CatalogSection section;
  final List<CatalogItem> items;
}

/// Novedad de catálogo (`GET /catalog/announcements`).
final class CatalogAnnouncement {
  const CatalogAnnouncement({
    this.id = '',
    required this.contentId,
    required this.createdAt,
    this.title,
    this.kind,
    this.type,
    this.posterUrl,
    this.backdropUrl,
    this.description,
    this.detectedAt,
    this.publishedAt,
    this.seriesId,
    this.seasonNumber,
    this.episodeNumber,
    this.available = true,
    this.detailPath,
  });

  final String id;
  final String contentId;
  final DateTime createdAt;
  final String? title;
  final String? kind;
  final String? type;
  final String? posterUrl;
  final String? backdropUrl;
  final String? description;
  final DateTime? detectedAt;
  final DateTime? publishedAt;
  final String? seriesId;
  final int? seasonNumber;
  final int? episodeNumber;
  final bool available;
  final String? detailPath;

  CatalogAnnouncementType? get announcementType =>
      CatalogAnnouncementType.parse(type ?? kind);
}

enum CatalogAnnouncementType {
  movie,
  series,
  episode;

  static CatalogAnnouncementType? parse(String? raw) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'MOVIE':
      case 'VOD':
        return CatalogAnnouncementType.movie;
      case 'SERIES':
        return CatalogAnnouncementType.series;
      case 'EPISODE':
        return CatalogAnnouncementType.episode;
      default:
        return null;
    }
  }
}

final class CatalogAnnouncementPage {
  const CatalogAnnouncementPage({
    required this.items,
    required this.hasMore,
    this.nextCursor,
    this.syncCursor,
  });

  final List<CatalogAnnouncement> items;
  final bool hasMore;
  final String? nextCursor;
  final String? syncCursor;
}

final class HomeFeed {
  const HomeFeed({this.heroes = const [], this.rails = const []});

  /// Candidatos del banner superior (carrusel aleatorio en Home).
  final List<CatalogItem> heroes;
  final List<HomeRail> rails;

  CatalogItem? get hero => heroes.isEmpty ? null : heroes.first;

  bool get isEmpty =>
      heroes.isEmpty && rails.every((rail) => rail.items.isEmpty);
}

/// Detalle de película o serie (GET vod/series by id).
final class ContentDetails {
  const ContentDetails({
    required this.id,
    required this.name,
    required this.section,
    this.posterUrl,
    this.backdropUrl,
    this.plot,
    this.year,
    this.rating,
    this.duration,
    this.genre,
    this.cast,
    this.director,
    this.seasons = const [],
    this.episodes = const [],
  });

  final String id;
  final String name;
  final CatalogSection section;
  final String? posterUrl;

  /// Fondo ancho de ficha. Nunca usar el póster como backdrop.
  final String? backdropUrl;
  final String? plot;
  final String? year;
  final String? rating;
  final String? duration;
  final String? genre;
  final String? cast;
  final String? director;
  final List<ContentSeason> seasons;
  final List<ContentEpisode> episodes;

  String get description {
    final text = plot?.trim();
    if (text == null || text.isEmpty) {
      return 'Sin descripción disponible.';
    }
    return text;
  }
}

final class ContentSeason {
  const ContentSeason({
    required this.number,
    required this.name,
    required this.episodeCount,
    this.posterUrl,
  });

  final int number;
  final String name;
  final int episodeCount;
  final String? posterUrl;
}

final class ContentEpisode {
  const ContentEpisode({
    required this.id,
    required this.seasonNumber,
    required this.name,
    this.episodeNumber,
    this.plot,
    this.duration,
    this.posterUrl,
  });

  final String id;
  final int seasonNumber;
  final String name;
  final int? episodeNumber;
  final String? plot;
  final String? duration;
  final String? posterUrl;
}

/// Programa de la guía EPG (respuesta normalizada del backend COTAS).
final class EpgProgram {
  const EpgProgram({
    required this.id,
    required this.title,
    this.description,
    this.start,
    this.end,
    this.startAt,
    this.endAt,
  });

  final String id;
  final String title;
  final String? description;
  final String? start;
  final String? end;
  final DateTime? startAt;
  final DateTime? endAt;

  /// Progreso 0–100 del programa en emisión; null si no hay ventanas fiables.
  int? progressPercent([DateTime? at]) {
    final startMs = startAt?.millisecondsSinceEpoch;
    final endMs = endAt?.millisecondsSinceEpoch;
    if (startMs == null || endMs == null || endMs <= startMs) {
      return null;
    }
    final now = (at ?? DateTime.now()).millisecondsSinceEpoch;
    if (now < startMs) {
      return 0;
    }
    if (now >= endMs) {
      return 100;
    }
    return (((now - startMs) / (endMs - startMs)) * 100).round();
  }
}

final class ChannelEpgGuide {
  const ChannelEpgGuide({
    required this.streamId,
    required this.generatedAt,
    this.now,
    this.next,
    this.items = const [],
  });

  final String streamId;
  final DateTime generatedAt;
  final EpgProgram? now;
  final EpgProgram? next;
  final List<EpgProgram> items;

  bool get isEmpty => items.isEmpty && now == null && next == null;
}

final class LiveEpgBatch {
  const LiveEpgBatch({required this.generatedAt, required this.channels});

  final DateTime generatedAt;
  final List<ChannelEpgGuide> channels;
}
