import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/features/playback/domain/playback_models.dart';

final class PlaybackApi {
  const PlaybackApi(this._client);

  final ApiClient _client;

  Future<PlaybackAuthorization> authorize(PlaybackRequest request) async {
    final response = await _client.send(
      method: 'POST',
      path: ApiPaths.playbackAuthorizations,
      jsonBody: request.toJson(),
      authenticated: true,
    );
    return _parse(response.json);
  }

  Future<List<SeriesSeason>> seasons(String seriesId) async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.seriesSeasons(seriesId),
      authenticated: true,
      allowRetry: true,
    );
    final body = response.json;
    if (body is! Map) {
      throw const MalformedResponseFailure();
    }
    final items = body['items'];
    if (items is! List) {
      throw const MalformedResponseFailure();
    }
    return items.map(_parseSeason).toList(growable: false);
  }

  Future<List<SeriesEpisode>> episodes({
    required String seriesId,
    required int seasonNumber,
  }) async {
    final response = await _client.send(
      method: 'GET',
      path: ApiPaths.seriesEpisodes(seriesId, seasonNumber),
      authenticated: true,
      allowRetry: true,
    );
    final body = response.json;
    if (body is! Map) {
      throw const MalformedResponseFailure();
    }
    final items = body['items'];
    if (items is! List) {
      throw const MalformedResponseFailure();
    }
    return items.map(_parseEpisode).toList(growable: false);
  }

  PlaybackAuthorization _parse(Object? json) {
    if (json is! Map) {
      throw const MalformedResponseFailure();
    }
    final contentType = json['contentType'];
    final streamId = _asId(json['streamId']);
    final titleRaw = json['title'];
    final title = titleRaw is String
        ? titleRaw.trim()
        : (titleRaw == null ? '' : '$titleRaw'.trim());
    final delivery = json['delivery'];
    final protocolHint = json['protocolHint'];
    final streamUrl = json['streamUrl'];
    final embedded = json['accessMaterialEmbedded'];
    // delivery: "direct" (URL embebida / proxy ticket). No reescribir streamUrl.
    if (contentType is! String ||
        streamId == null ||
        streamId.isEmpty ||
        streamId.length > 64 ||
        title.length > 300 ||
        (delivery != null &&
            delivery is! String) ||
        (delivery is String &&
            delivery != 'direct' &&
            delivery != 'proxy') ||
        protocolHint is! String ||
        (protocolHint != 'hls' && protocolHint != 'progressive') ||
        streamUrl is! String ||
        streamUrl.isEmpty ||
        streamUrl.length > 2048 ||
        embedded != true) {
      throw const MalformedResponseFailure();
    }
    final type = switch (contentType) {
      'live' => PlaybackContentType.live,
      'vod' => PlaybackContentType.vod,
      'series' => PlaybackContentType.series,
      _ => throw const MalformedResponseFailure(),
    };
    final uri = Uri.tryParse(streamUrl);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      throw const MalformedResponseFailure();
    }
    return PlaybackAuthorization(
      contentType: type,
      streamId: streamId,
      title: title,
      delivery: delivery is String ? delivery : 'direct',
      protocolHint: protocolHint,
      // Usar streamUrl tal cual (proxy API p. ej. /playback/media/{ticket}).
      // No reescribir a 10.10.0.100 ni a XUI público.
      streamUrl: uri,
      accessMaterialEmbedded: true,
    );
  }

  SeriesSeason _parseSeason(Object? raw) {
    if (raw is! Map) {
      throw const MalformedResponseFailure();
    }
    final number = _asInt(raw['number']);
    final name = raw['name'];
    final episodeCount = _asInt(raw['episodeCount']);
    if (number == null ||
        number < 0 ||
        name is! String ||
        name.isEmpty ||
        episodeCount == null ||
        episodeCount < 0) {
      throw const MalformedResponseFailure();
    }
    return SeriesSeason(number: number, name: name, episodeCount: episodeCount);
  }

  SeriesEpisode _parseEpisode(Object? raw) {
    if (raw is! Map) {
      throw const MalformedResponseFailure();
    }
    final id = _asId(raw['id']);
    final seasonNumber = _asInt(raw['seasonNumber']);
    final name = raw['name'];
    final episodeNumber = raw['episodeNumber'] == null
        ? null
        : _asInt(raw['episodeNumber']);
    if (id == null ||
        seasonNumber == null ||
        name is! String ||
        name.isEmpty) {
      throw const MalformedResponseFailure();
    }
    if (raw['episodeNumber'] != null && episodeNumber == null) {
      throw const MalformedResponseFailure();
    }
    return SeriesEpisode(
      id: id,
      seasonNumber: seasonNumber,
      name: name,
      episodeNumber: episodeNumber,
    );
  }

  int? _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  String? _asId(Object? value) {
    if (value is String && value.isNotEmpty) {
      return value;
    }
    if (value is int && value >= 0) {
      return '$value';
    }
    if (value is num && value >= 0 && value == value.roundToDouble()) {
      return '${value.toInt()}';
    }
    return null;
  }
}
