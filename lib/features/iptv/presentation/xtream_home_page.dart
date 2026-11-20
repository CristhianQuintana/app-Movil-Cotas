import 'package:appcotasiptv/app/app_dependencies.dart';
import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/account/presentation/account_sheet.dart';
import 'package:appcotasiptv/core/network/network_probe.dart';
import 'package:appcotasiptv/core/performance/adaptive_image_manager.dart';
import 'package:appcotasiptv/core/performance/performance_config.dart';
import 'package:appcotasiptv/core/performance/performance_manager.dart';
import 'package:appcotasiptv/features/downloads/application/download_controller.dart';
import 'package:appcotasiptv/features/downloads/domain/download_models.dart';
import 'package:appcotasiptv/features/iptv/application/xtream_catalog_controller.dart';
import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';
import 'package:appcotasiptv/features/iptv/presentation/xtream_series_page.dart';
import 'package:appcotasiptv/features/playback/domain/playback_models.dart';
import 'package:appcotasiptv/features/playback/presentation/player_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class XtreamHomePage extends StatefulWidget {
  const XtreamHomePage({
    super.key,
    required this.dependencies,
    required this.onSignOut,
  });

  final AppDependencies dependencies;
  final Future<void> Function() onSignOut;

  @override
  State<XtreamHomePage> createState() => _XtreamHomePageState();
}

class _XtreamHomePageState extends State<XtreamHomePage> {
  XtreamKind _kind = XtreamKind.live;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.dependencies.xtreamCatalogController.load(XtreamKind.live);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _select(XtreamKind kind) {
    setState(() {
      _kind = kind;
      _search.clear();
    });
    final state = widget.dependencies.xtreamCatalogController.stateFor(kind);
    if (state.entries.isEmpty && !state.loading) {
      widget.dependencies.xtreamCatalogController.load(kind);
    }
  }

  Future<void> _download(XtreamEntry entry) async {
    final accountId = widget.dependencies.sessionController.profile?.id;
    if (accountId == null || entry.kind != XtreamKind.vod) {
      return;
    }
    final extension = (entry.containerExtension ?? 'mp4').replaceAll('.', '');
    final ok = await widget.dependencies.downloadController.start(
      accountUserId: accountId,
      mode: 'xtream',
      contentId: entry.id,
      title: entry.name,
      extension: extension,
      posterUrl: entry.posterUrl,
      backdropUrl: entry.backgroundUrl,
      resolve: () async {
        if (!isDownloadableExtension(extension)) {
          return null;
        }
        final request = PlaybackRequest(
          contentType: PlaybackContentType.vod,
          streamId: entry.id,
          title: entry.name,
          containerExtension: extension,
        );
        final granted = await widget.dependencies.xtreamPlaybackController
            .authorize(request);
        if (granted == null || granted.protocolHint == 'hls') {
          return null;
        }
        return DownloadTarget(
          uri: granted.streamUrl,
          extension: extension,
          headers: await widget.dependencies.xtreamPlaybackController
              .playerHeaders(granted.streamUrl),
        );
      },
    );
    final message = widget.dependencies.downloadController.message;
    if (!ok && message != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _open(XtreamEntry entry) async {
    if (entry.kind == XtreamKind.vod) {
      final accountId = widget.dependencies.sessionController.profile?.id;
      final saved = accountId == null
          ? null
          : widget.dependencies.downloadController.find(
              accountUserId: accountId,
              mode: 'xtream',
              contentId: entry.id,
            );
      final local = saved == null
          ? null
          : widget.dependencies.downloadController.localPath(saved);
      if (local != null && !await const DnsNetworkProbe().isOnline && mounted) {
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => PlayerPage(
              localPath: local,
              request: PlaybackRequest(
                contentType: PlaybackContentType.vod,
                streamId: entry.id,
                title: entry.name,
              ),
            ),
          ),
        );
        return;
      }
    }
    if (entry.kind == XtreamKind.series) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => XtreamSeriesPage(
            entry: entry,
            catalog: widget.dependencies.xtreamCatalogController,
            playback: widget.dependencies.xtreamPlaybackController,
          ),
        ),
      );
      return;
    }
    final request = PlaybackRequest(
      contentType: entry.kind == XtreamKind.live
          ? PlaybackContentType.live
          : PlaybackContentType.vod,
      streamId: entry.id,
      title: entry.name,
      containerExtension: entry.containerExtension,
    );
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PlayerPage(
          controller: widget.dependencies.xtreamPlaybackController,
          request: request,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = widget.dependencies.xtreamCatalogController;
    return Scaffold(
      key: const Key('xtream-home'),
      backgroundColor: CotasColors.background,
      appBar: AppBar(
        backgroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text(UiText.iptvXtreamTitle),
        actions: [
          IconButton(
            key: const Key('account-menu'),
            onPressed: () => showServiceAccountSheet(
              context: context,
              dependencies: widget.dependencies,
              onSignOut: widget.onSignOut,
              showCotasServiceTools: false,
            ),
            icon: const Icon(Icons.person_outline_rounded),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: catalog,
        builder: (context, _) {
          final state = catalog.stateFor(_kind);
          final term = _search.text.trim().toLowerCase();
          final visible = term.isEmpty
              ? state.entries
              : state.entries
                    .where((item) => item.name.toLowerCase().contains(term))
                    .toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: _KindBar(
                  selected: _kind,
                  onSelected: _select,
                ),
              ),
              if (state.categories.isNotEmpty)
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(UiText.myDevicesFilterAll),
                          selected: state.categoryId == null,
                          onSelected: (_) => catalog.load(_kind),
                        ),
                      ),
                      for (final category in state.categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(category.name),
                            selected: state.categoryId == category.id,
                            onSelected: (_) => catalog.load(
                              _kind,
                              categoryId: category.id,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  key: const Key('xtream-search'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: UiText.tabSearch,
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(child: _body(state, visible)),
            ],
          );
        },
      ),
    );
  }

  Widget _body(XtreamSectionState state, List<XtreamEntry> visible) {
    if (state.loading && visible.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.message != null && visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(state.message!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => widget.dependencies.xtreamCatalogController.load(
                  _kind,
                  categoryId: state.categoryId,
                  force: true,
                ),
                child: Text(UiText.iptvRetry),
              ),
            ],
          ),
        ),
      );
    }
    if (visible.isEmpty) {
      return Center(child: Text(UiText.iptvEmptySection));
    }
    return RefreshIndicator(
      onRefresh: () => widget.dependencies.xtreamCatalogController.load(
        _kind,
        categoryId: state.categoryId,
        force: true,
      ),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: visible.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = visible[index];
          if (item.kind == XtreamKind.live) {
            return ListTile(
              key: Key('xtream-item-${item.id}'),
              tileColor: CotasColors.surfaceHigh,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              leading: _Poster(url: item.imageUrl),
              title: Text(item.name),
              onTap: () => _open(item),
            );
          }
          return _MediaCard(
            item: item,
            onTap: () => _open(item),
            trailing: item.kind == XtreamKind.vod
                ? _XtreamDownloadAction(
                    downloads: widget.dependencies.downloadController,
                    accountUserId:
                        widget.dependencies.sessionController.profile?.id,
                    contentId: item.id,
                    onDownload: () => _download(item),
                  )
                : null,
          );
        },
      ),
    );
  }
}

class _KindBar extends StatelessWidget {
  const _KindBar({required this.selected, required this.onSelected});

  final XtreamKind selected;
  final ValueChanged<XtreamKind> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: CotasColors.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final kind in XtreamKind.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: _KindChip(
                  label: switch (kind) {
                    XtreamKind.live => UiText.catalogLive,
                    XtreamKind.vod => UiText.catalogVod,
                    XtreamKind.series => UiText.catalogSeries,
                  },
                  selected: kind == selected,
                  onTap: () => onSelected(kind),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? CotasColors.brandBlue : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : CotasColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MediaCard extends StatelessWidget {
  const _MediaCard({
    required this.item,
    required this.onTap,
    required this.trailing,
  });

  final XtreamEntry item;
  final VoidCallback onTap;
  final Widget? trailing;

  int _decode(BuildContext context, double logical) {
    return AdaptiveImageManager.decodeWidth(
      logicalWidth: logical,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      config: PerformanceScope.maybeOf(context)?.config ?? PerformanceConfig.high,
    );
  }

  @override
  Widget build(BuildContext context) {
    final backdrop = item.backgroundUrl;
    final poster = item.posterUrl;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('xtream-item-${item.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF102033),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                if (backdrop != null && backdrop.isNotEmpty)
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.22,
                      child: CachedNetworkImage(
                        imageUrl: backdrop,
                        fit: BoxFit.cover,
                        memCacheWidth: _decode(context, 280),
                        errorWidget: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 72,
                          height: 108,
                          child: poster != null && poster.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: poster,
                                  fit: BoxFit.cover,
                                  memCacheWidth: _decode(context, 72),
                                  errorWidget: (_, _, _) =>
                                      const ColoredBox(color: Color(0xFF0D2036)),
                                )
                              : const ColoredBox(
                                  color: Color(0xFF0D2036),
                                  child: Icon(
                                    Icons.movie_outlined,
                                    color: Colors.white70,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            if (item.rating != null && item.rating!.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                item.rating!,
                                style: const TextStyle(
                                  color: CotasColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _XtreamDownloadAction extends StatefulWidget {
  const _XtreamDownloadAction({
    required this.downloads,
    required this.accountUserId,
    required this.contentId,
    required this.onDownload,
  });

  final DownloadController downloads;
  final String? accountUserId;
  final String contentId;
  final VoidCallback onDownload;

  @override
  State<_XtreamDownloadAction> createState() => _XtreamDownloadActionState();
}

class _XtreamDownloadActionState extends State<_XtreamDownloadAction> {
  bool _armed = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.downloads,
      builder: (context, _) {
        final accountId = widget.accountUserId;
        final record = accountId == null
            ? null
            : widget.downloads.find(
                accountUserId: accountId,
                mode: 'xtream',
                contentId: widget.contentId,
              );
        final phase = record?.phase;
        if (phase == DownloadPhase.running || phase == DownloadPhase.pending) {
          return SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                  value: record?.progress,
                ),
              ),
            ),
          );
        }
        if (phase == DownloadPhase.completed) {
          if (!_armed) {
            return const SizedBox.shrink();
          }
          return const SizedBox(
            width: 48,
            height: 48,
            child: Icon(Icons.check_rounded, color: Colors.white),
          );
        }
        return IconButton(
          key: Key('xtream-download-${widget.contentId}'),
          tooltip: UiText.downloadsAction,
          onPressed: () {
            setState(() => _armed = true);
            widget.onDownload();
          },
          icon: const Icon(Icons.download_rounded),
        );
      },
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final image = url;
    if (image == null || image.isEmpty) {
      return const SizedBox(
        width: 48,
        height: 48,
        child: Icon(Icons.movie_outlined),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CachedNetworkImage(
        imageUrl: image,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        memCacheWidth: AdaptiveImageManager.decodeWidth(
          logicalWidth: 48,
          devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
          config: PerformanceScope.maybeOf(context)?.config ?? PerformanceConfig.high,
        ),
        errorWidget: (_, _, _) => const Icon(Icons.broken_image_outlined),
      ),
    );
  }
}
