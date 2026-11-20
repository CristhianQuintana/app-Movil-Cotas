import 'package:appcotasiptv/core/performance/device_capability_service.dart';
import 'package:appcotasiptv/core/performance/performance_profile.dart';
import 'package:flutter/material.dart';

/// Las mismas funciones en los tres perfiles. Solo cambia el coste visual.
const performanceFeatures = <String>{
  'login',
  'register',
  'google',
  'xtream',
  'cotas',
  'catalog',
  'search',
  'player',
  'downloads',
  'offline',
  'sessions',
  'settings',
};

/// Parámetros visuales y de memoria de un perfil.
final class PerformanceConfig {
  const PerformanceConfig({
    required this.profile,
    required this.cardExpansion,
    required this.decorativeMotion,
    required this.blurEnabled,
    required this.shadowScale,
    required this.imageDecodeScale,
    required this.imageDecodeMinPx,
    required this.imageDecodeMaxPx,
    required this.imageFade,
    required this.imageCacheEntries,
    required this.imageCacheBytes,
    required this.precacheAccessImages,
    required this.instantPageTransitions,
  });

  final PerformanceProfile profile;
  final Duration cardExpansion;
  final bool decorativeMotion;
  final bool blurEnabled;
  final double shadowScale;
  final double imageDecodeScale;
  final int imageDecodeMinPx;
  final int imageDecodeMaxPx;
  final Duration imageFade;
  final int imageCacheEntries;
  final int imageCacheBytes;
  final bool precacheAccessImages;
  final bool instantPageTransitions;

  bool get keepsAllFeatures => true;

  static const high = PerformanceConfig(
    profile: PerformanceProfile.high,
    cardExpansion: Duration(milliseconds: 560),
    decorativeMotion: true,
    blurEnabled: true,
    shadowScale: 1,
    imageDecodeScale: 1,
    imageDecodeMinPx: 96,
    imageDecodeMaxPx: 720,
    imageFade: Duration(milliseconds: 60),
    imageCacheEntries: 80,
    imageCacheBytes: 48 << 20,
    precacheAccessImages: true,
    instantPageTransitions: false,
  );

  static const balanced = PerformanceConfig(
    profile: PerformanceProfile.balanced,
    cardExpansion: Duration(milliseconds: 340),
    decorativeMotion: true,
    blurEnabled: false,
    shadowScale: 0.45,
    imageDecodeScale: 0.85,
    imageDecodeMinPx: 96,
    imageDecodeMaxPx: 540,
    imageFade: Duration(milliseconds: 40),
    imageCacheEntries: 56,
    imageCacheBytes: 32 << 20,
    precacheAccessImages: false,
    instantPageTransitions: false,
  );

  static const low = PerformanceConfig(
    profile: PerformanceProfile.low,
    cardExpansion: Duration.zero,
    decorativeMotion: false,
    blurEnabled: false,
    shadowScale: 0,
    imageDecodeScale: 0.6,
    imageDecodeMinPx: 72,
    imageDecodeMaxPx: 360,
    imageFade: Duration.zero,
    imageCacheEntries: 32,
    imageCacheBytes: 16 << 20,
    precacheAccessImages: false,
    instantPageTransitions: true,
  );

  static PerformanceConfig of(PerformanceProfile profile) {
    return switch (profile) {
      PerformanceProfile.high => high,
      PerformanceProfile.balanced => balanced,
      PerformanceProfile.low => low,
    };
  }
}

/// Ajuste de reproducción. No elige una resolución que la fuente no ofrece.
final class PlaybackTuning {
  const PlaybackTuning({
    required this.bufferBytes,
    required this.preferHardwareDecoder,
    required this.forcedHeight,
    required this.qualityNote,
  });

  /// Igual al búfer que ya usaba el reproductor.
  static const standard = PlaybackTuning(
    bufferBytes: 32 * 1024 * 1024,
    preferHardwareDecoder: true,
    forcedHeight: null,
    qualityNote: singleVariantNote,
  );

  final int bufferBytes;
  final bool preferHardwareDecoder;

  /// Siempre null: la app no fuerza 4K, Full HD ni otra altura.
  final int? forcedHeight;
  final String qualityNote;
}

const singleVariantNote =
    'La fuente entrega una sola variante. No se cambia la resolución.';

PlaybackTuning playbackTuning({
  required PerformanceProfile profile,
  required DeviceSnapshot device,
  required ConnectivityReading network,
}) {
  var buffer = switch (profile) {
    PerformanceProfile.high => 32 * 1024 * 1024,
    PerformanceProfile.balanced => 24 * 1024 * 1024,
    PerformanceProfile.low => 12 * 1024 * 1024,
  };
  final slow =
      network.online &&
      network.latencyMs != null &&
      network.latencyMs! > 800;
  if (profile == PerformanceProfile.low && slow) {
    buffer = 16 * 1024 * 1024;
  }
  final preferHardware =
      !device.decodersKnown || device.hardwareVideoDecoders.isNotEmpty;
  return PlaybackTuning(
    bufferBytes: buffer,
    preferHardwareDecoder: preferHardware,
    forcedHeight: null,
    qualityNote: singleVariantNote,
  );
}

ThemeData adaptPerformanceTheme(ThemeData theme, PerformanceConfig config) {
  if (!config.instantPageTransitions && config.profile == PerformanceProfile.high) {
    return theme;
  }
  final builder = config.instantPageTransitions
      ? const _InstantPageTransitions()
      : const _ShortFadePageTransitions();
  return theme.copyWith(
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {for (final platform in TargetPlatform.values) platform: builder},
    ),
  );
}

class _InstantPageTransitions extends PageTransitionsBuilder {
  const _InstantPageTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

class _ShortFadePageTransitions extends PageTransitionsBuilder {
  const _ShortFadePageTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final opacity = CurvedAnimation(
      parent: animation,
      curve: const Interval(0, 0.45, curve: Curves.easeOut),
    );
    return FadeTransition(opacity: opacity, child: child);
  }
}
