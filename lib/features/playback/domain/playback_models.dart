import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';

enum PlaybackContentType { live, vod, series }

final class PlaybackRequest {
  const PlaybackRequest({
    required this.contentType,
    required this.streamId,
    required this.title,
    this.seriesId,
    this.seasonNumber,
    this.containerExtension,
  });

  final PlaybackContentType contentType;
  final String streamId;
  final String title;
  final String? seriesId;
  final int? seasonNumber;

  /// Solo lo usa el modo Xtream para armar la URL. No se envía a la API COTAS.
  final String? containerExtension;

  factory PlaybackRequest.fromCatalogItem(CatalogItem item) {
    switch (item.section) {
      case CatalogSection.live:
        return PlaybackRequest(
          contentType: PlaybackContentType.live,
          streamId: item.id,
          title: item.name,
        );
      case CatalogSection.vod:
        return PlaybackRequest(
          contentType: PlaybackContentType.vod,
          streamId: item.id,
          title: item.name,
        );
      case CatalogSection.series:
        throw StateError('Las series requieren elegir un episodio.');
    }
  }

  Map<String, Object?> toJson() {
    return {
      'contentType': contentType.name,
      'streamId': streamId,
      if (seriesId != null) 'seriesId': seriesId,
      if (seasonNumber != null) 'seasonNumber': seasonNumber,
    };
  }
}

/// Autorización en memoria. No persistir ni registrar [streamUrl].
final class PlaybackAuthorization {
  const PlaybackAuthorization({
    required this.contentType,
    required this.streamId,
    required this.title,
    required this.delivery,
    required this.protocolHint,
    required this.streamUrl,
    required this.accessMaterialEmbedded,
  });

  final PlaybackContentType contentType;
  final String streamId;
  final String title;
  final String delivery;
  final String protocolHint;
  final Uri streamUrl;
  final bool accessMaterialEmbedded;

  @override
  String toString() =>
      'PlaybackAuthorization(contentType: $contentType, streamId: $streamId, title: $title)';
}

final class SeriesSeason {
  const SeriesSeason({
    required this.number,
    required this.name,
    required this.episodeCount,
  });

  final int number;
  final String name;
  final int episodeCount;
}

final class SeriesEpisode {
  const SeriesEpisode({
    required this.id,
    required this.seasonNumber,
    required this.name,
    this.episodeNumber,
  });

  final String id;
  final int seasonNumber;
  final String name;
  final int? episodeNumber;
}
