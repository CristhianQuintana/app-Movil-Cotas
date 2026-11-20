import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/core/network/media_url_rewrite.dart';
import 'package:appcotasiptv/core/performance/adaptive_image_manager.dart';
import 'package:appcotasiptv/core/performance/performance_config.dart';
import 'package:appcotasiptv/core/performance/performance_manager.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_image_cache.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class CatalogPoster extends StatelessWidget {
  const CatalogPoster({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.memCacheWidth,
    this.borderRadius,
    this.onError,
    this.errorBuilder,
  });

  final String? imageUrl;
  final BoxFit fit;

  /// Ancho de decodificación en px. Si es null, se calcula del layout × DPR.
  final int? memCacheWidth;
  final BorderRadius? borderRadius;
  final VoidCallback? onError;
  final WidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    final url = MediaUrlRewrite.rewrite(imageUrl)?.trim();
    final radius = borderRadius ?? BorderRadius.circular(14);
    if (url == null || url.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onError?.call());
      return errorBuilder?.call(context) ??
          DecoratedBox(
            decoration: BoxDecoration(
              color: CotasColors.surfaceHigh,
              borderRadius: radius,
            ),
            child: const Center(
              child: Icon(
                Icons.movie_outlined,
                color: CotasColors.outline,
                size: 36,
              ),
            ),
          );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final visual =
            PerformanceScope.maybeOf(context)?.config ?? PerformanceConfig.high;
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final logical = constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : 160.0;
        final decoded = memCacheWidth ??
            AdaptiveImageManager.decodeWidth(
              logicalWidth: logical,
              devicePixelRatio: dpr,
              config: visual,
            );
        return ClipRRect(
          borderRadius: radius,
          child: CachedNetworkImage(
            imageUrl: url,
            cacheManager: CatalogImageCache.manager,
            fit: fit,
            memCacheWidth: decoded,
            fadeInDuration: visual.imageFade,
            fadeOutDuration: Duration.zero,
            httpHeaders: CatalogImageCache.imageHeaders,
            placeholder: (_, _) => const ColoredBox(
              color: CotasColors.surfaceHigh,
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            errorWidget: (context, _, _) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                onError?.call();
              });
              return errorBuilder?.call(context) ??
                  const ColoredBox(
                    color: CotasColors.surfaceHigh,
                    child: Center(
                      child: Icon(
                        Icons.movie_outlined,
                        color: CotasColors.outline,
                      ),
                    ),
                  );
            },
          ),
        );
      },
    );
  }
}
