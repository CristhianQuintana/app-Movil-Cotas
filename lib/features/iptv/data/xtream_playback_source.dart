import 'package:appcotasiptv/features/iptv/data/xtream_client.dart';
import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';
import 'package:appcotasiptv/features/playback/data/playback_repository.dart';
import 'package:appcotasiptv/features/playback/domain/playback_models.dart';

/// Arma la URL del panel. No pide autorización al backend COTAS.
final class XtreamPlaybackSource implements PlaybackSource {
  XtreamPlaybackSource({
    required this._client,
    required this._readCredentials,
  });

  final XtreamClient _client;
  final XtreamCredentials? Function() _readCredentials;

  @override
  Future<PlaybackAuthorization> authorize(PlaybackRequest request) async {
    final credentials = _readCredentials();
    if (credentials == null) {
      throw StateError('No hay conexión Xtream.');
    }
    final kind = switch (request.contentType) {
      PlaybackContentType.live => XtreamKind.live,
      PlaybackContentType.vod => XtreamKind.vod,
      PlaybackContentType.series => XtreamKind.series,
    };
    final extension = request.containerExtension;
    return PlaybackAuthorization(
      contentType: request.contentType,
      streamId: request.streamId,
      title: request.title,
      delivery: 'direct',
      protocolHint: kind == XtreamKind.live ? 'hls' : 'progressive',
      streamUrl: _client.streamUri(
        credentials: credentials,
        kind: kind,
        id: request.streamId,
        containerExtension: extension,
      ),
      accessMaterialEmbedded: true,
    );
  }

  @override
  Future<List<SeriesEpisode>> episodes({
    required String seriesId,
    required int seasonNumber,
  }) async {
    return const [];
  }

  @override
  Future<Map<String, String>> playerHeaders(Uri streamUrl) async {
    return const {
      'User-Agent':
          'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 '
          '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
      'Accept': '*/*',
      'Connection': 'keep-alive',
    };
  }

  @override
  Future<List<SeriesSeason>> seasons(String seriesId) async {
    return const [];
  }
}
