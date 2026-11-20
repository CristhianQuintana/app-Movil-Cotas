import 'package:appcotasiptv/core/performance/performance_config.dart';
import 'package:flutter/painting.dart';

/// Limita la caché de bitmaps. No toca credenciales ni descargas en disco.
final class MemoryManager {
  void apply(PerformanceConfig config) {
    try {
      final cache = PaintingBinding.instance.imageCache;
      cache.maximumSize = config.imageCacheEntries;
      cache.maximumSizeBytes = config.imageCacheBytes;
    } on Object {
      // Sin binding de pintado (pruebas unitarias).
    }
  }

  void releaseLiveImages() {
    try {
      PaintingBinding.instance.imageCache.clearLiveImages();
    } on Object {
      // Sin binding de pintado.
    }
  }
}
