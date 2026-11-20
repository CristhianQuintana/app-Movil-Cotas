import 'dart:async';
import 'dart:math';

import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/catalog/presentation/widgets/catalog_poster.dart';
import 'package:appcotasiptv/features/catalog/presentation/widgets/nuevo_badge.dart';
import 'package:flutter/material.dart';

/// Banner cinematográfico a casi pantalla completa, sin tarjeta, con fade a negro.
class HomeHeroCarousel extends StatefulWidget {
  const HomeHeroCarousel({
    super.key,
    required this.items,
    required this.onPlay,
    this.interval = const Duration(seconds: 7),
  });

  final List<CatalogItem> items;
  final ValueChanged<CatalogItem> onPlay;
  final Duration interval;

  @override
  State<HomeHeroCarousel> createState() => _HomeHeroCarouselState();
}

class _HomeHeroCarouselState extends State<HomeHeroCarousel> {
  final _random = Random();
  Timer? _timer;
  int _index = 0;
  late List<CatalogItem> _slides;
  final Set<String> _failed = {};

  @override
  void initState() {
    super.initState();
    _slides = _withPosters(widget.items);
    if (_slides.length > 1) {
      _index = _random.nextInt(_slides.length);
      _startTimer();
    }
  }

  @override
  void didUpdateWidget(covariant HomeHeroCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items) {
      _slides = _withPosters(widget.items)
          .where((item) => !_failed.contains(_keyOf(item)))
          .toList(growable: false);
      _index = _slides.isEmpty ? 0 : _index.clamp(0, _slides.length - 1);
      _timer?.cancel();
      if (_slides.length > 1) {
        _startTimer();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  List<CatalogItem> _withPosters(List<CatalogItem> items) {
    return items.where((item) => item.hasPoster).toList(growable: false);
  }

  String _keyOf(CatalogItem item) => '${item.section.name}:${item.id}';

  void _startTimer() {
    _timer = Timer.periodic(widget.interval, (_) => _advance());
  }

  void _advance() {
    if (!mounted || _slides.length < 2) {
      return;
    }
    setState(() {
      if (_slides.length == 2) {
        _index = 1 - _index;
        return;
      }
      var next = _random.nextInt(_slides.length);
      while (next == _index) {
        next = _random.nextInt(_slides.length);
      }
      _index = next;
    });
  }

  void _dropBroken(CatalogItem item) {
    final key = _keyOf(item);
    if (_failed.contains(key)) {
      return;
    }
    _failed.add(key);
    if (!mounted) {
      return;
    }
    setState(() {
      _slides = _slides.where((entry) => _keyOf(entry) != key).toList();
      if (_slides.isEmpty) {
        _index = 0;
        _timer?.cancel();
        return;
      }
      _index = _index.clamp(0, _slides.length - 1);
      if (_slides.length < 2) {
        _timer?.cancel();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_slides.isEmpty) {
      return const SizedBox.shrink();
    }
    final item = _slides[_index.clamp(0, _slides.length - 1)];
    final screenHeight = MediaQuery.sizeOf(context).height;
    final heroHeight = (screenHeight * 0.62).clamp(360.0, 640.0);

    return SizedBox(
      height: heroHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 700),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: KeyedSubtree(
              key: ValueKey(_keyOf(item)),
              child: CatalogPoster(
                imageUrl: item.imageUrl,
                borderRadius: BorderRadius.zero,
                onError: () => _dropBroken(item),
                errorBuilder: (_) => const SizedBox.shrink(),
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33000000),
                  Color(0x00000000),
                  Color(0x99000000),
                  Color(0xFF000000),
                ],
                stops: [0, 0.28, 0.68, 1],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x99000000), Color(0x00000000)],
                stops: [0, 0.22],
              ),
            ),
          ),
          if (item.isNew)
            const Positioned(
              top: 0,
              right: 0,
              child: NuevoBadge(size: 118),
            ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              focusColor: Colors.transparent,
              onTap: () => widget.onPlay(item),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: CotasColors.secondary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _badgeFor(item.section),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      child: Text(
                        item.name,
                        key: ValueKey('hero-title-${item.id}'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.08,
                              color: Colors.white,
                              shadows: const [
                                Shadow(
                                  color: Color(0x99000000),
                                  blurRadius: 12,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                      ),
                    ),
                    if (item.year != null || item.rating != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        [
                          if (item.year != null) item.year!,
                          if (item.rating != null) '★ ${item.rating}',
                        ].join(' · '),
                        style: const TextStyle(
                          color: CotasColors.onSurfaceVariant,
                          fontSize: 14,
                        ),
                      ),
                    ],
                    if (_slides.length > 1) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          for (var i = 0; i < _slides.length && i < 8; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: i == _index ? 18 : 6,
                              height: 6,
                              margin: const EdgeInsets.only(right: 5),
                              decoration: BoxDecoration(
                                color: i == _index
                                    ? Colors.white
                                    : Colors.white38,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _badgeFor(CatalogSection section) {
    switch (section) {
      case CatalogSection.live:
        return 'EN VIVO';
      case CatalogSection.vod:
        return 'PELÍCULA';
      case CatalogSection.series:
        return 'SERIE';
    }
  }
}
