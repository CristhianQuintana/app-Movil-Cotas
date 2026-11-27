import 'dart:async';

import 'package:appcotasiptv/app/app_dependencies.dart';
import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/performance/adaptive_image_manager.dart';
import 'package:appcotasiptv/core/performance/performance_config.dart';
import 'package:appcotasiptv/core/performance/performance_manager.dart';
import 'package:appcotasiptv/features/account/presentation/account_sheet.dart';
import 'package:appcotasiptv/features/catalog/application/catalog_controller.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/catalog/presentation/channel_detail_page.dart';
import 'package:appcotasiptv/features/catalog/presentation/content_detail_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Catálogo de la línea demo. Misma disposición que STREAM CODE; los datos
/// salen de la API COTAS, nunca del panel demo.
class DemoCatalogPage extends StatefulWidget {
  const DemoCatalogPage({
    super.key,
    required this.dependencies,
    required this.onSignOut,
  });

  final AppDependencies dependencies;
  final Future<void> Function() onSignOut;

  @override
  State<DemoCatalogPage> createState() => _DemoCatalogPageState();
}

class _DemoCatalogPageState extends State<DemoCatalogPage> {
  CatalogSection _section = CatalogSection.vod;
  final _search = TextEditingController();
  Timer? _searchDebounce;

  CatalogController get catalog => widget.dependencies.catalogController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      catalog.tab = BrowseTab.movies;
      for (final section in CatalogSection.values) {
        catalog.loadSection(section, force: true);
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    catalog.tab = BrowseTab.home;
    super.dispose();
  }

  BrowseTab _tabFor(CatalogSection section) {
    return switch (section) {
      CatalogSection.live => BrowseTab.channels,
      CatalogSection.vod => BrowseTab.movies,
      CatalogSection.series => BrowseTab.series,
    };
  }

  void _select(CatalogSection section) {
    _searchDebounce?.cancel();
    _search.clear();
    setState(() => _section = section);
    catalog.tab = _tabFor(section);
    final state = catalog.stateFor(section);
    if (state.search.isNotEmpty || state.selectedCategoryId != null) {
      catalog.selectCategory(null);
      return;
    }
    if (state.phase != CatalogLoadPhase.loading && state.items.isEmpty) {
      catalog.loadSection(section, force: true);
    }
  }

  void _onSearch(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      catalog.tab = _tabFor(_section);
      catalog.search(value);
    });
  }

  void _open(CatalogItem item) {
    if (item.section == CatalogSection.live) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChannelDetailPage(
            channel: item,
            catalog: widget.dependencies.catalogRepository,
            playback: widget.dependencies.playbackController,
            schedule: widget.dependencies.scheduleController,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ContentDetailPage(
          item: item,
          catalog: widget.dependencies.catalogRepository,
          playback: widget.dependencies.playbackController,
          progress: widget.dependencies.progressController,
          preferences: widget.dependencies.preferencesController,
          downloads: widget.dependencies.downloadController,
          accountUserId: widget.dependencies.sessionController.profile?.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('demo-catalog'),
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
              showCotasServiceTools: true,
            ),
            icon: const Icon(Icons.person_outline_rounded),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: catalog,
        builder: (context, _) {
          final state = catalog.stateFor(_section);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: _KindBar(selected: _section, onSelected: _select),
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
                          selected: state.selectedCategoryId == null,
                          onSelected: (_) {
                            catalog.tab = _tabFor(_section);
                            catalog.selectCategory(null);
                          },
                        ),
                      ),
                      for (final category in state.categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(category.name),
                            selected: state.selectedCategoryId == category.id,
                            onSelected: (_) {
                              catalog.tab = _tabFor(_section);
                              catalog.selectCategory(category.id);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  key: const Key('demo-search'),
                  controller: _search,
                  onChanged: _onSearch,
                  decoration: InputDecoration(
                    hintText: UiText.tabSearch,
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(child: _body(state)),
            ],
          );
        },
      ),
    );
  }

  Widget _body(CatalogSectionState state) {
    final visible = state.items;
    if (state.phase == CatalogLoadPhase.loading && visible.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.sessionExpired && visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            state.message ?? 'No se pudo completar la conexión.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (state.phase == CatalogLoadPhase.failure && visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                state.message ?? 'No se pudo completar la conexión.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => catalog.loadSection(_section, force: true),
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
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 280) {
          catalog.tab = _tabFor(_section);
          catalog.loadMore();
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () => catalog.loadSection(_section, force: true),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          itemCount: visible.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final item = visible[index];
            if (item.section == CatalogSection.live) {
              return ListTile(
                key: Key('demo-item-${item.id}'),
                tileColor: CotasColors.surfaceHigh,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: _Poster(url: item.imageUrl),
                title: Text(item.name),
                onTap: () => _open(item),
              );
            }
            return _MediaCard(item: item, onTap: () => _open(item));
          },
        ),
      ),
    );
  }
}

class _KindBar extends StatelessWidget {
  const _KindBar({required this.selected, required this.onSelected});

  final CatalogSection selected;
  final ValueChanged<CatalogSection> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: CotasColors.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final section in CatalogSection.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: _KindChip(
                  label: switch (section) {
                    CatalogSection.live => UiText.catalogLive,
                    CatalogSection.vod => UiText.catalogVod,
                    CatalogSection.series => UiText.catalogSeries,
                  },
                  selected: section == selected,
                  onTap: () => onSelected(section),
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

class _Poster extends StatelessWidget {
  const _Poster({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final image = url?.trim();
    if (image == null || image.isEmpty) {
      return const Icon(Icons.live_tv_outlined);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CachedNetworkImage(
        imageUrl: image,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => const Icon(Icons.live_tv_outlined),
      ),
    );
  }
}

class _MediaCard extends StatelessWidget {
  const _MediaCard({required this.item, required this.onTap});

  final CatalogItem item;
  final VoidCallback onTap;

  int _decode(BuildContext context, double logical) {
    return AdaptiveImageManager.decodeWidth(
      logicalWidth: logical,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      config: PerformanceScope.maybeOf(context)?.config ?? PerformanceConfig.high,
    );
  }

  @override
  Widget build(BuildContext context) {
    final image = item.imageUrl?.trim();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('demo-item-${item.id}'),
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
                if (image != null && image.isNotEmpty)
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.22,
                      child: CachedNetworkImage(
                        imageUrl: image,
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
                          child: image != null && image.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: image,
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
                        child: Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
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
