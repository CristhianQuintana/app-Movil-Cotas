import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/playback/data/playback_repository.dart';
import 'package:appcotasiptv/features/playback/domain/playback_models.dart';
import 'package:flutter/foundation.dart';

enum PlaybackPhase { idle, authorizing, ready, failure }

final class PlaybackController extends ChangeNotifier {
  PlaybackController(this._repository);

  final PlaybackSource _repository;
  PlaybackPhase phase = PlaybackPhase.idle;
  PlaybackAuthorization? authorization;
  String? message;
  Object? _inFlight;

  Future<PlaybackAuthorization?> authorize(PlaybackRequest request) async {
    final token = Object();
    _inFlight = token;
    phase = PlaybackPhase.authorizing;
    authorization = null;
    message = null;
    notifyListeners();
    try {
      var granted = await _repository.authorize(request);
      if (!identical(_inFlight, token)) {
        return null;
      }
      // El authorize no debe enviar title; si la respuesta no lo trae, usar el local.
      if (granted.title.trim().isEmpty && request.title.trim().isNotEmpty) {
        granted = PlaybackAuthorization(
          contentType: granted.contentType,
          streamId: granted.streamId,
          title: request.title,
          delivery: granted.delivery,
          protocolHint: granted.protocolHint,
          streamUrl: granted.streamUrl,
          accessMaterialEmbedded: granted.accessMaterialEmbedded,
        );
      }
      authorization = granted;
      phase = PlaybackPhase.ready;
      message = null;
      notifyListeners();
      return granted;
    } on Object catch (error) {
      if (!identical(_inFlight, token)) {
        return null;
      }
      authorization = null;
      phase = PlaybackPhase.failure;
      message = error is AppFailure
          ? (request.contentType == PlaybackContentType.live
                ? (error is ApiFailure &&
                          (error.code == 'PLAYBACK_REFERENCE_REJECTED' ||
                              error.code == 'DEPENDENCY_UNAVAILABLE' ||
                              error.code == 'NOT_FOUND' ||
                              error.statusCode >= 500)
                      ? UiText.channelMaintenance
                      : error.userMessage)
                : error.userMessage)
          : UiText.playbackRejected;
      notifyListeners();
      return null;
    }
  }

  Future<Map<String, String>> playerHeaders(Uri streamUrl) {
    return _repository.playerHeaders(streamUrl);
  }

  Future<List<SeriesSeason>> loadSeasons(String seriesId) {
    return _repository.seasons(seriesId);
  }

  Future<List<SeriesEpisode>> loadEpisodes({
    required String seriesId,
    required int seasonNumber,
  }) {
    return _repository.episodes(seriesId: seriesId, seasonNumber: seasonNumber);
  }

  void clear() {
    _inFlight = null;
    authorization = null;
    phase = PlaybackPhase.idle;
    message = null;
    notifyListeners();
  }
}
