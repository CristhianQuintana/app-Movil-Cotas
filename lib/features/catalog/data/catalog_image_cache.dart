import 'dart:io';

import 'package:appcotasiptv/core/network/media_url_rewrite.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/io_client.dart';

/// Caché de discos/memoria para pósters. Precarga tras el login para que Home
/// y las pestañas pinten desde caché en lugar de esperar la red.
abstract final class CatalogImageCache {
  /// v2: invalida entradas fallidas contra hosts LAN/HTTP previos.
  static const cacheKey = 'cotasCatalogImages_v2';

  static const imageHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
    'Accept': 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
  };

  static final CacheManager manager = CacheManager(
    Config(
      cacheKey,
      stalePeriod: const Duration(days: 14),
      maxNrOfCacheObjects: 1600,
      fileService: _catalogImageFileService(),
    ),
  );

  static HttpFileService _catalogImageFileService() {
    final httpClient = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..idleTimeout = const Duration(seconds: 15)
      ..autoUncompress = true;
    return HttpFileService(httpClient: IOClient(httpClient))
      ..concurrentFetches = 12;
  }

  static Future<void> prefetch(Iterable<String?> urls, {int limit = 36}) async {
    final unique = <String>{};
    for (final url in urls) {
      final value = MediaUrlRewrite.rewrite(url)?.trim();
      if (value == null || value.isEmpty) {
        continue;
      }
      if (!value.startsWith('http://') && !value.startsWith('https://')) {
        continue;
      }
      // En builds sin cleartext, no gastar cola en http:// (fallará siempre).
      if (value.startsWith('http://') && !value.contains('/media/asset')) {
        continue;
      }
      unique.add(value);
      if (unique.length >= limit) {
        break;
      }
    }
    if (unique.isEmpty) {
      return;
    }
    const batch = 12;
    final list = unique.toList(growable: false);
    for (var i = 0; i < list.length; i += batch) {
      final slice = list.skip(i).take(batch);
      await Future.wait(
        slice.map((url) async {
          try {
            await manager
                .downloadFile(url, authHeaders: imageHeaders)
                .timeout(const Duration(seconds: 8));
          } catch (_) {
            // Una imagen fallida no bloquea el resto del catálogo.
          }
        }),
      );
    }
  }

  static Future<void> precacheInContext(
    BuildContext context,
    Iterable<String?> urls, {
    int limit = 16,
  }) async {
    var count = 0;
    for (final url in urls) {
      final value = MediaUrlRewrite.rewrite(url)?.trim();
      if (value == null || value.isEmpty) {
        continue;
      }
      if (value.startsWith('http://') && !value.contains('/media/asset')) {
        continue;
      }
      try {
        await precacheImage(
          CachedNetworkImageProvider(value, cacheManager: manager),
          context,
        );
      } catch (_) {}
      count += 1;
      if (count >= limit) {
        break;
      }
    }
  }
}
