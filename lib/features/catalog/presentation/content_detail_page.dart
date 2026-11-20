import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/core/network/network_probe.dart';
import 'package:appcotasiptv/core/performance/performance_manager.dart';
import 'package:appcotasiptv/features/downloads/presentation/movie_download_button.dart';
import 'package:appcotasiptv/features/downloads/application/download_controller.dart';
import 'package:appcotasiptv/features/downloads/domain/download_models.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_repository.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/catalog/presentation/widgets/catalog_poster.dart';
import 'package:appcotasiptv/features/playback/application/playback_controller.dart';
import 'package:appcotasiptv/features/playback/domain/playback_models.dart';
import 'package:appcotasiptv/features/playback/presentation/player_page.dart';
import 'package:appcotasiptv/features/preferences/application/preferences_controller.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:appcotasiptv/features/progress/application/progress_controller.dart';
import 'package:appcotasiptv/features/progress/domain/playback_progress.dart';
import 'package:flutter/material.dart';

class ContentDetailPage extends StatefulWidget {
  const ContentDetailPage({
    super.key,
    required this.item,
    required this.catalog,
    required this.playback,
    this.progress,
    this.preferences,
    this.initialEpisodeId,
    this.initialSeasonNumber,
    this.initialEpisodeNumber,
    this.onContentUnavailable,
    this.downloads,
    this.accountUserId,
  });

  final CatalogItem item;
  final CatalogRepository catalog;
  final PlaybackController playback;
  final ProgressController? progress;
  final PreferencesController? preferences;
  final String? initialEpisodeId;
  final int? initialSeasonNumber;
  final int? initialEpisodeNumber;
  final VoidCallback? onContentUnavailable;
  final DownloadController? downloads;
  final String? accountUserId;

  @override
  State<ContentDetailPage> createState() => _ContentDetailPageState();
}

class _ContentDetailPageState extends State<ContentDetailPage> {
  static const _pageInset = EdgeInsets.fromLTRB(20, 16, 20, 32);
  static const _textStyle = TextStyle(
    color: CotasColors.onSurfaceVariant,
    height: 1.45,
    fontSize: 15,
  );

  bool _loading = true;
  String? _error;
  ContentDetails? _details;
  final Set<int> _expandedSeasons = {};
  final Map<int, List<ContentEpisode>> _episodesBySeason = {};
  final Set<int> _loadingSeasons = {};
  final Set<int> _fetchedSeasons = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final details = await widget.catalog.details(widget.item);
      if (!mounted) {
        return;
      }
      final bySeason = <int, List<ContentEpisode>>{};
      for (final episode in details.episodes) {
        bySeason
            .putIfAbsent(episode.seasonNumber, () => <ContentEpisode>[])
            .add(episode);
      }
      setState(() {
        _details = details;
        _episodesBySeason
          ..clear()
          ..addAll(bySeason);
        _fetchedSeasons
          ..clear()
          ..addAll(bySeason.keys);
        _loading = false;
      });
      if (widget.initialEpisodeId != null) {
        await _openInitialEpisode(details);
        return;
      }
      // Si el detalle trae temporadas pero sin episodios, cargar la primera al abrir.
      if (widget.item.section == CatalogSection.series &&
          details.seasons.isNotEmpty) {
        final first = details.seasons.first;
        setState(() => _expandedSeasons.add(first.number));
        await _ensureSeasonEpisodes(first);
      }
    } on AppFailure catch (error) {
      if (error is ApiFailure && error.statusCode == 404) {
        widget.onContentUnavailable?.call();
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error.userMessage;
      });
    }
  }

  Future<void> _openInitialEpisode(ContentDetails details) async {
    final targetId = widget.initialEpisodeId;
    if (targetId == null) {
      return;
    }
    for (final episode in details.episodes) {
      if (episode.id == targetId) {
        await _playEpisode(episode);
        return;
      }
    }
    final episodeNumber = widget.initialEpisodeNumber;
    if (episodeNumber != null) {
      final episode = details.episodes
          .where(
            (item) =>
                item.episodeNumber == episodeNumber &&
                (widget.initialSeasonNumber == null ||
                    item.seasonNumber == widget.initialSeasonNumber),
          )
          .firstOrNull;
      if (episode != null) {
        await _playEpisode(episode);
        return;
      }
    }
    final seasons = details.seasons;
    final preferredSeason = widget.initialSeasonNumber;
    final candidates = preferredSeason == null
        ? seasons
        : [
            ...seasons.where((season) => season.number == preferredSeason),
            ...seasons.where((season) => season.number != preferredSeason),
          ];
    for (final season in candidates) {
      if (!mounted) {
        return;
      }
      setState(() => _expandedSeasons.add(season.number));
      await _ensureSeasonEpisodes(season);
      final episodes = _episodesBySeason[season.number] ?? const [];
      final episode =
          episodes.where((item) => item.id == targetId).firstOrNull ??
          (widget.initialEpisodeNumber == null
              ? null
              : episodes
                    .where(
                      (item) =>
                          item.episodeNumber == widget.initialEpisodeNumber,
                    )
                    .firstOrNull);
      if (episode != null) {
        await _playEpisode(episode);
        return;
      }
    }
    if (mounted) {
      widget.onContentUnavailable?.call();
      setState(() => _error = UiText.notificationEpisodeUnavailable);
    }
  }

  Future<void> _ensureSeasonEpisodes(ContentSeason season) async {
    final existing = _episodesBySeason[season.number];
    if ((existing != null && existing.isNotEmpty) ||
        _fetchedSeasons.contains(season.number) ||
        _loadingSeasons.contains(season.number)) {
      return;
    }
    setState(() => _loadingSeasons.add(season.number));
    try {
      final episodes = await widget.playback.loadEpisodes(
        seriesId: widget.item.id,
        seasonNumber: season.number,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _episodesBySeason[season.number] = episodes
            .map(
              (episode) => ContentEpisode(
                id: episode.id,
                seasonNumber: episode.seasonNumber,
                name: episode.name,
                episodeNumber: episode.episodeNumber,
              ),
            )
            .toList(growable: false);
        _fetchedSeasons.add(season.number);
        _loadingSeasons.remove(season.number);
      });
    } on AppFailure catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _fetchedSeasons.add(season.number);
        _loadingSeasons.remove(season.number);
        _error = error.userMessage;
      });
    }
  }

  Future<DownloadTarget?> _cotasDownloadTarget() async {
    final granted = await widget.playback.authorize(
      PlaybackRequest(
        contentType: PlaybackContentType.vod,
        streamId: widget.item.id,
        title: _details?.name ?? widget.item.name,
      ),
    );
    if (granted == null || granted.protocolHint != 'progressive') {
      return null;
    }
    final name = granted.streamUrl.pathSegments.isEmpty
        ? ''
        : granted.streamUrl.pathSegments.last;
    final dot = name.lastIndexOf('.');
    final extension = dot < 0 ? 'mp4' : name.substring(dot + 1);
    if (!isDownloadableExtension(extension)) {
      return null;
    }
    return DownloadTarget(
      uri: granted.streamUrl,
      extension: extension,
      headers: await widget.playback.playerHeaders(granted.streamUrl),
    );
  }

  Future<void> _playVod() async {
    final downloads = widget.downloads;
    final accountId = widget.accountUserId;
    if (downloads != null && accountId != null) {
      final saved = downloads.find(
        accountUserId: accountId,
        mode: 'cotas',
        contentId: widget.item.id,
      );
      final local = saved == null ? null : downloads.localPath(saved);
      if (local != null && !await const DnsNetworkProbe().isOnline && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PlayerPage(
              localPath: local,
              request: PlaybackRequest(
                contentType: PlaybackContentType.vod,
                streamId: widget.item.id,
                title: _details?.name ?? widget.item.name,
              ),
            ),
          ),
        );
        return;
      }
    }
    final details = _details;
    final prefs = widget.preferences?.preferences;
    if (prefs?.confirmBeforePlay == true) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(UiText.playNow),
          content: Text(details?.name ?? widget.item.name),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(UiText.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(UiText.playNow),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) {
        return;
      }
    }
    final progressKey = PlaybackProgressEntry.keyForVod(widget.item.id);
    final saved = prefs?.continueWatching == true
        ? widget.progress?.of(progressKey)
        : null;
    if (!mounted) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayerPage(
          controller: widget.playback,
          request: PlaybackRequest(
            contentType: PlaybackContentType.vod,
            streamId: widget.item.id,
            title: details?.name ?? widget.item.name,
          ),
          progress: widget.progress,
          resumePositionMs: saved?.positionMs,
        ),
      ),
    );
  }

  Future<void> _playEpisode(ContentEpisode episode) async {
    final seriesName = _details?.name ?? widget.item.name;
    final label = episode.episodeNumber == null
        ? episode.name
        : 'E${episode.episodeNumber} · ${episode.name}';
    final prefs = widget.preferences?.preferences;
    if (prefs?.confirmBeforePlay == true) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(UiText.playNow),
          content: Text('$seriesName · $label'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(UiText.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(UiText.playNow),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) {
        return;
      }
    }
    final progressKey = PlaybackProgressEntry.keyForEpisode(
      seriesId: widget.item.id,
      seasonNumber: episode.seasonNumber,
      episodeId: episode.id,
    );
    final saved = prefs?.continueWatching == true
        ? widget.progress?.of(progressKey)
        : null;
    if (!mounted) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayerPage(
          controller: widget.playback,
          request: PlaybackRequest(
            contentType: PlaybackContentType.series,
            streamId: episode.id,
            title: '$seriesName · $label',
            seriesId: widget.item.id,
            seasonNumber: episode.seasonNumber,
          ),
          progress: widget.progress,
          resumePositionMs: saved?.positionMs,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = _details;
    return Scaffold(
      key: const Key('content-detail'),
      backgroundColor: CotasColors.background,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && details == null
          ? _ErrorBody(message: _error!, onRetry: _load)
          : CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  expandedHeight: 360,
                  backgroundColor: Colors.black,
                  surfaceTintColor: Colors.transparent,
                  scrolledUnderElevation: 0,
                  flexibleSpace: FlexibleSpaceBar(
                    background: _DetailHero(
                      backdropUrl: _backdropFor(details),
                      posterUrl: details?.posterUrl ?? widget.item.imageUrl,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: _pageInset,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          details?.name ?? widget.item.name,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.2,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(_metaLine(details), style: _textStyle),
                        if (details?.genre != null &&
                            details!.genre!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            '${UiText.contentGenre}: ${details.genre}',
                            style: _textStyle,
                          ),
                        ],
                        if (widget.item.section == CatalogSection.vod) ...[
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            key: const Key('detail-play'),
                            onPressed: _playVod,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(UiText.playNow),
                            style: FilledButton.styleFrom(
                              backgroundColor: CotasColors.secondary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(52),
                            ),
                          ),
                          if (widget.downloads != null &&
                              widget.accountUserId != null)
                            MovieDownloadButton(
                              downloads: widget.downloads!,
                              accountUserId: widget.accountUserId!,
                              mode: 'cotas',
                              contentId: widget.item.id,
                              title: details?.name ?? widget.item.name,
                              extension: 'mp4',
                              posterUrl: details?.posterUrl ?? widget.item.imageUrl,
                              backdropUrl: _backdropFor(details),
                              resolve: _cotasDownloadTarget,
                            ),
                        ],
                        const SizedBox(height: 22),
                        Text(
                          UiText.contentDescription,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        _ExpandableDescription(
                          key: const Key('detail-description'),
                          text: _descriptionText(details),
                          style: _textStyle,
                        ),
                        if (widget.item.section == CatalogSection.series) ...[
                          const SizedBox(height: 24),
                          Text(
                            UiText.contentSeasons,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          if ((details?.seasons ?? const []).isEmpty)
                            Text(UiText.catalogEmpty, style: _textStyle)
                          else
                            ...details!.seasons.map(_seasonTile),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: const TextStyle(color: CotasColors.error),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _seasonTile(ContentSeason season) {
    final expanded = _expandedSeasons.contains(season.number);
    final loading = _loadingSeasons.contains(season.number);
    final fetched = _fetchedSeasons.contains(season.number);
    final episodes = _episodesBySeason[season.number] ?? const [];
    final count = episodes.isNotEmpty ? episodes.length : season.episodeCount;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: CotasColors.surfaceHigh,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white12),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: Key('season-${season.number}'),
            initiallyExpanded: expanded,
            tilePadding: const EdgeInsets.symmetric(horizontal: 16),
            childrenPadding: EdgeInsets.zero,
            onExpansionChanged: (open) async {
              setState(() {
                if (open) {
                  _expandedSeasons.add(season.number);
                } else {
                  _expandedSeasons.remove(season.number);
                }
              });
              if (open) {
                await _ensureSeasonEpisodes(season);
              }
            },
            title: Text(
              season.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '$count ${UiText.contentEpisodes}',
              style: const TextStyle(
                color: CotasColors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            children: [
              if (loading || (expanded && !fetched && episodes.isEmpty))
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (episodes.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Text(UiText.catalogEmpty, style: _textStyle),
                )
              else
                ...episodes.map((episode) {
                  final label = episode.episodeNumber == null
                      ? episode.name
                      : 'E${episode.episodeNumber} · ${episode.name}';
                  final status =
                      widget.progress?.episodeStatus(
                        seriesId: widget.item.id,
                        seasonNumber: episode.seasonNumber,
                        episodeId: episode.id,
                      ) ??
                      WatchStatus.notStarted;
                  final statusText = switch (status) {
                    WatchStatus.completed => UiText.watchCompleted,
                    WatchStatus.inProgress => UiText.watchInProgress,
                    WatchStatus.notStarted => null,
                  };
                  return ListTile(
                    key: Key('episode-${episode.id}'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: Icon(
                      status == WatchStatus.completed
                          ? Icons.check_circle
                          : status == WatchStatus.inProgress
                          ? Icons.timelapse
                          : Icons.play_circle_outline,
                      semanticLabel: statusText,
                    ),
                    title: Text(
                      label,
                      style: TextStyle(
                        color: status == WatchStatus.completed
                            ? CotasColors.onSurfaceVariant
                            : Colors.white,
                        fontWeight: status == WatchStatus.inProgress
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      [
                        if (statusText != null) statusText,
                        if (episode.plot != null && episode.plot!.isNotEmpty)
                          episode.plot!,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _textStyle.copyWith(fontSize: 13),
                    ),
                    trailing: const Icon(Icons.play_arrow_rounded),
                    onTap: () => _playEpisode(episode),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  /// Solo `backdropUrl` del backend; nunca el póster como fondo.
  String? _backdropFor(ContentDetails? details) {
    final backdrop = details?.backdropUrl?.trim();
    if (backdrop == null || backdrop.isEmpty) {
      return null;
    }
    final poster = (details?.posterUrl ?? widget.item.imageUrl)?.trim();
    if (poster != null && poster == backdrop) {
      return null;
    }
    return backdrop;
  }

  String _descriptionText(ContentDetails? details) {
    final plot = details?.plot?.trim();
    if (plot == null || plot.isEmpty) {
      return UiText.contentNoDescription;
    }
    return plot;
  }

  String _metaLine(ContentDetails? details) {
    final parts = <String>[
      if (widget.item.section == CatalogSection.vod) 'PELÍCULA',
      if (widget.item.section == CatalogSection.series) 'SERIE',
      if (details?.year != null && details!.year!.isNotEmpty) details.year!,
      if (details?.rating != null && details!.rating!.isNotEmpty)
        '★ ${details.rating}',
      if (details?.duration != null && details!.duration!.isNotEmpty)
        details.duration!,
    ];
    return parts.join(' · ');
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(UiText.retry)),
          ],
        ),
      ),
    );
  }
}

/// Cabecera: backdrop a ancho completo (o negro plano) y póster `contain` delante.
class _DetailHero extends StatelessWidget {
  const _DetailHero({required this.backdropUrl, required this.posterUrl});

  final String? backdropUrl;
  final String? posterUrl;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top + kToolbarHeight;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (backdropUrl != null)
          CatalogPoster(
            imageUrl: backdropUrl,
            fit: BoxFit.cover,
            borderRadius: BorderRadius.zero,
          )
        else
          const ColoredBox(color: Color(0xFF0B0B0B)),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x99000000), Color(0x55000000), Color(0xFF000000)],
              stops: [0, 0.45, 1],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(40, topInset, 40, 20),
          child: Center(
            child: SizedBox(
              key: const Key('detail-poster'),
              width: 170,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: (PerformanceScope.maybeOf(context)?.config.shadowScale ?? 1) <= 0
                      ? const []
                      : [
                          BoxShadow(
                            color: const Color(0x99000000),
                            blurRadius: 24 * (PerformanceScope.maybeOf(context)?.config.shadowScale ?? 1),
                            offset: const Offset(0, 8),
                          ),
                        ],
                ),
                child: CatalogPoster(
                  imageUrl: posterUrl,
                  fit: BoxFit.contain,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Descripción colapsable con "Ver más / Ver menos" solo si el texto es largo.
class _ExpandableDescription extends StatefulWidget {
  const _ExpandableDescription({
    super.key,
    required this.text,
    required this.style,
  });

  final String text;
  final TextStyle style;

  @override
  State<_ExpandableDescription> createState() => _ExpandableDescriptionState();
}

class _ExpandableDescriptionState extends State<_ExpandableDescription> {
  static const _collapsedLines = 4;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          maxLines: _collapsedLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final isLong = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.topLeft,
              child: Text(
                widget.text,
                style: widget.style,
                maxLines: _expanded || !isLong ? null : _collapsedLines,
                overflow: _expanded || !isLong
                    ? TextOverflow.clip
                    : TextOverflow.ellipsis,
              ),
            ),
            if (isLong)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: const Key('detail-description-toggle'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: CotasColors.brandBlueBright,
                  ),
                  onPressed: () => setState(() => _expanded = !_expanded),
                  child: Text(
                    _expanded ? UiText.contentShowLess : UiText.contentShowMore,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
