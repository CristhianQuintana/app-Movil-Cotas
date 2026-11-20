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
  PlaybackRepository({required this.api, required this.auth});

  final PlaybackApi api;
  final AuthRepository auth;

  @override
  Future<PlaybackAuthorization> authorize(PlaybackRequest request) {
    return auth.withAuthorizedRetry(() => api.authorize(request));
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
