import 'package:appcotasiptv/core/performance/performance_config.dart';
import 'package:appcotasiptv/core/performance/performance_profile.dart';

/// Ancho de decodificación según el tamaño en pantalla y el perfil.
abstract final class AdaptiveImageManager {
  static int decodeWidth({
    required double logicalWidth,
    required double devicePixelRatio,
    required PerformanceConfig config,
  }) {
    final logical = logicalWidth.isFinite && logicalWidth > 0
        ? logicalWidth
        : 160.0;
    final ratio = devicePixelRatio.isFinite && devicePixelRatio > 0
        ? devicePixelRatio
        : 1.0;
    final scaled = (logical * ratio * config.imageDecodeScale).round();
    return scaled.clamp(config.imageDecodeMinPx, config.imageDecodeMaxPx);
  }

  static int prefetchLimit(PerformanceConfig config, int requested) {
    if (requested < 1) {
      return 1;
    }
    final scaled = switch (config.profile) {
      PerformanceProfile.high => requested,
      PerformanceProfile.balanced => (requested * 2) ~/ 3,
      PerformanceProfile.low => (requested * 2) ~/ 5,
    };
    if (scaled < 6) {
      return requested < 6 ? requested : 6;
    }
    return scaled > requested ? requested : scaled;
  }
}
