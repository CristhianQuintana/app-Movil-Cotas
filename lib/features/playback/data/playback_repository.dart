import 'package:appcotasiptv/core/config/app_config.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/iptv/data/xtream_client.dart';
import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';
import 'package:appcotasiptv/features/playback/data/playback_api.dart';
import 'package:appcotasiptv/features/playback/domain/playback_models.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';

/// Fuente de reproducción. El modo COTAS y Xtream implementan el mismo contrato.
abstract interface class PlaybackSource {
  Future<PlaybackAuthorization> authorize(PlaybackRequest request);

  Future<Map<String, String>> playerHeaders(Uri streamUrl);

  Future<List<SeriesSeason>> seasons(String seriesId);

  Future<List<SeriesEpisode>> episodes({
    required String seriesId,
    required int seasonNumber,
  });
}

final class PlaybackRepository implements PlaybackSource {
  PlaybackRepository({
    required this.api,
    required this.auth,
    this.isDemoLine,
    this.demoStreams,
  });

  final PlaybackApi api;
  final AuthRepository auth;

  /// Verdadero solo con la línea demo ya abierta.
  final bool Function()? isDemoLine;

  /// Arma la URL directa del panel demo. No se usa en líneas reales.
  final XtreamClient? demoStreams;

  @override
  Future<PlaybackAuthorization> authorize(PlaybackRequest request) async {
    try {
      return await auth.withAuthorizedRetry(() => api.authorize(request));
    } on ApiFailure catch (error) {
      final direct = _demoStream(request, error);
      if (direct != null) {
        return direct;
      }
      rethrow;
    }
  }

  /// El backend demo a veces no puede firmar el ticket. En ese caso se abre
  /// el mismo archivo que ya reproduce STREAM CODE.
  PlaybackAuthorization? _demoStream(PlaybackRequest request, ApiFailure error) {
    final streams = demoStreams;
    final demo = isDemoLine?.call() ?? false;
    final rejected = error.code == 'PLAYBACK_REFERENCE_REJECTED' || error.statusCode >= 500;
    if (!demo || streams == null || !rejected) {
      return null;
    }
    final kind = switch (request.contentType) {
      PlaybackContentType.live => XtreamKind.live,
      PlaybackContentType.vod => XtreamKind.vod,
      PlaybackContentType.series => XtreamKind.series,
    };
    return PlaybackAuthorization(
      contentType: request.contentType,
      streamId: request.streamId,
      title: request.title,
      delivery: 'direct',
      protocolHint: kind == XtreamKind.live ? 'hls' : 'progressive',
      streamUrl: streams.streamUri(
        credentials: XtreamCredentials(
          server: AppConfig.demoPanelOrigin,
          username: AppConfig.demoLineUsername,
          password: AppConfig.demoLinePassword,
        ),
        kind: kind,
        id: request.streamId,
        containerExtension: request.containerExtension,
      ),
      accessMaterialEmbedded: true,
    );
  }

  /// Cabeceras del player. El proxy `/playback/media/{ticket}` autentica por
  /// ticket opaco en la URL (sin JWT), mismo origen API pública.
  @override
  Future<Map<String, String>> playerHeaders(Uri streamUrl) async {
    return const <String, String>{
      'User-Agent':
          'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 '
          '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
      'Accept': '*/*',
      'Connection': 'keep-alive',
    };
  }

  @override
  Future<List<SeriesSeason>> seasons(String seriesId) {
    return auth.withAuthorizedRetry(() => api.seasons(seriesId));
  }

  @override
  Future<List<SeriesEpisode>> episodes({
    required String seriesId,
    required int seasonNumber,
  }) {
    return auth.withAuthorizedRetry(
      () => api.episodes(seriesId: seriesId, seasonNumber: seasonNumber),
    );
  }
}
