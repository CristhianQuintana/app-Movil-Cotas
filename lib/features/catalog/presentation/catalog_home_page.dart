import 'package:appcotasiptv/app/app_dependencies.dart';
import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/app/widgets/catalog_side_drawer.dart';
import 'package:appcotasiptv/features/account/presentation/account_sheet.dart';
import 'package:appcotasiptv/features/catalog/application/catalog_controller.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/catalog/presentation/channel_detail_page.dart';
import 'package:appcotasiptv/features/catalog/presentation/content_detail_page.dart';
import 'package:appcotasiptv/features/catalog/presentation/tv_guide_panel.dart';
import 'package:appcotasiptv/features/catalog/presentation/widgets/catalog_poster.dart';
import 'package:appcotasiptv/features/catalog/presentation/widgets/home_hero_carousel.dart';
import 'package:appcotasiptv/features/catalog/presentation/widgets/nuevo_badge.dart';

import 'dart:async';

import 'package:appcotasiptv/features/notifications/presentation/notifications_page.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:appcotasiptv/features/schedule/application/schedule_controller.dart';
import 'package:appcotasiptv/features/schedule/domain/schedule_models.dart';
import 'package:appcotasiptv/features/schedule/presentation/program_search_panel.dart';
import 'package:appcotasiptv/features/schedule/presentation/reminders_page.dart';
import 'package:appcotasiptv/features/session/application/session_controller.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class CatalogHomePage extends StatefulWidget {
  const CatalogHomePage({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<CatalogHomePage> createState() => _CatalogHomePageState();
}

enum _ChannelsSearchMode { channels, programs }

class _CatalogHomePageState extends State<CatalogHomePage> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  _ChannelsSearchMode _channelsMode = _ChannelsSearchMode.channels;
  Timer? _programSearchDebounce;

  CatalogController get catalog => widget.dependencies.catalogController;
  SessionController get session => widget.dependencies.sessionController;

  List<CatalogDrawerDestination> get _drawerDestinations => [
    CatalogDrawerDestination(
      key: const Key('tab-home'),
      tab: BrowseTab.home,
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: UiText.tabHome,
    ),
    CatalogDrawerDestination(
      key: const Key('tab-vod'),
      tab: BrowseTab.movies,
      icon: Icons.movie_outlined,
      selectedIcon: Icons.movie_rounded,
      label: UiText.catalogVod,
    ),
    CatalogDrawerDestination(
      key: const Key('tab-series'),
      tab: BrowseTab.series,
      icon: Icons.tv_outlined,
      selectedIcon: Icons.tv_rounded,
      label: UiText.catalogSeries,
    ),
    CatalogDrawerDestination(
      key: const Key('tab-live'),
      tab: BrowseTab.channels,
      icon: Icons.live_tv_outlined,
      selectedIcon: Icons.live_tv_rounded,
      label: UiText.catalogLive,
    ),
    CatalogDrawerDestination(
      key: const Key('tab-reminders'),
      tab: BrowseTab.reminders,
      icon: Icons.alarm_outlined,
      selectedIcon: Icons.alarm_rounded,
      label: UiText.myReminders,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      catalog.open();
    });
  }

  @override
  void dispose() {
    _programSearchDebounce?.cancel();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onProgramSearchChanged(String term) {
    // Cambia entre guía TV y resultados de búsqueda al cruzar 2 caracteres.
    setState(() {});
    final schedule = widget.dependencies.scheduleController;
    schedule.markSearchLoading(term);
    _programSearchDebounce?.cancel();
    _programSearchDebounce = Timer(const Duration(milliseconds: 450), () {
      schedule.searchPrograms(term);
    });
  }

  void _openProgramHit(EpgProgramHit hit) {
    final item = CatalogItem(
      id: hit.channelId,
      name: hit.channelName,
      section: CatalogSection.live,
      imageUrl: hit.channelIconUrl,
    );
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
  }

  String _searchHint() {
    switch (catalog.tab) {
      case BrowseTab.movies:
        return UiText.catalogSearchMoviesHint;
      case BrowseTab.series:
        return UiText.catalogSearchSeriesHint;
      case BrowseTab.channels:
        return _channelsMode == _ChannelsSearchMode.programs
            ? UiText.searchProgramsHint
            : UiText.catalogSearchChannelsHint;
      case BrowseTab.search:
        return UiText.catalogSearchGlobalHint;
      case BrowseTab.home:
      case BrowseTab.reminders:
        return UiText.catalogSearchHint;
    }
  }

  bool get _inProgramsMode =>
      catalog.tab == BrowseTab.channels &&
      _channelsMode == _ChannelsSearchMode.programs;

  /// Quita el filtro de búsqueda de la sección activa si lo hubiera.
  void _clearActiveSectionSearch() {
    final state = catalog.currentSectionState;
    if (state != null && state.search.isNotEmpty) {
      unawaited(catalog.clearSectionFilters());
    }
  }

  void _clearSearchField() {
    _search.clear();
    _programSearchDebounce?.cancel();
    final schedule = widget.dependencies.scheduleController;
    if (catalog.tab == BrowseTab.search) {
      unawaited(catalog.searchAll(''));
      schedule.clearSearch();
    } else if (_inProgramsMode) {
      schedule.clearSearch();
      setState(() {});
    } else {
      unawaited(catalog.clearSectionFilters());
    }
  }

  void _submitSearch(String term) {
    final trimmed = term.trim();
    final schedule = widget.dependencies.scheduleController;
    _programSearchDebounce?.cancel();
    if (catalog.tab == BrowseTab.search) {
      unawaited(catalog.searchAll(trimmed));
      if (trimmed.isEmpty) {
        schedule.clearSearch();
      } else {
        unawaited(schedule.searchPrograms(trimmed));
      }
      return;
    }
    if (_inProgramsMode) {
      unawaited(schedule.searchPrograms(trimmed));
      return;
    }
    if (trimmed.isEmpty) {
      unawaited(catalog.clearSectionFilters());
      return;
    }
    unawaited(catalog.search(trimmed));
  }

  void _onCategory(String? categoryId) {
    // La búsqueda de la sección se limpia en el controlador; vacía el campo.
    _search.clear();
    unawaited(catalog.selectCategory(categoryId));
  }

  void _onDrawerSelect(BrowseTab tab) {
    if (tab == catalog.tab) {
      return;
    }
    final schedule = widget.dependencies.scheduleController;
    // Al salir de una sección con búsqueda activa, la deja sin filtrar.
    _clearActiveSectionSearch();
    if (tab != BrowseTab.search) {
      _search.clear();
    }
    _programSearchDebounce?.cancel();
    schedule.clearSearch();
    if (tab == BrowseTab.channels) {
      // Volver siempre a lista de canales (no dejar pegado "Programas").
      setState(() => _channelsMode = _ChannelsSearchMode.channels);
    }
    if (tab == BrowseTab.reminders) {
      schedule.loadReminders();
    }
    catalog.selectTab(tab);
  }

  void _openSearch() {
    final schedule = widget.dependencies.scheduleController;
    if (catalog.tab != BrowseTab.search) {
      _clearActiveSectionSearch();
    }
    _search.text = catalog.globalSearchQuery;
    _search.selection = TextSelection.collapsed(offset: _search.text.length);
    _programSearchDebounce?.cancel();
    if (catalog.globalSearchQuery.isEmpty) {
      schedule.clearSearch();
    } else {
      unawaited(schedule.searchPrograms(catalog.globalSearchQuery));
    }
    catalog.selectTab(BrowseTab.search);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _searchFocus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final inbox = widget.dependencies.inboxController;
    return ListenableBuilder(
      listenable: Listenable.merge([catalog, session, inbox]),
      builder: (context, _) {
        final profile = session.profile;
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: CotasColors.background,
          drawer: CatalogSideDrawer(
            currentTab: catalog.tab,
            destinations: _drawerDestinations,
            onSearch: _openSearch,
            onSelect: _onDrawerSelect,
          ),
          body: SafeArea(
            key: const Key('catalog-home'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopBar(
                  profile: profile,
                  unreadNotifications: inbox.unreadCount,
                  onOpenMenu: () => _scaffoldKey.currentState?.openDrawer(),
                  onOpenNotifications: () async {
                    await inbox.syncReminders(
                      widget.dependencies.scheduleController.reminders,
                    );
                    if (!context.mounted) {
                      return;
                    }
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => NotificationsPage(
                          inbox: inbox,
                          catalogRepository:
                              widget.dependencies.catalogRepository,
                        ),
                      ),
                    );
                  },
                  onOpenAccount: () => showServiceAccountSheet(
                    context: context,
                    dependencies: widget.dependencies,
                    onSignOut: _confirmSignOut,
                    showCotasServiceTools: true,
                  ),
                ),
                if (catalog.tab == BrowseTab.channels)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                    child: SegmentedButton<_ChannelsSearchMode>(
                      segments: [
                        ButtonSegment(
                          value: _ChannelsSearchMode.channels,
                          label: Text(UiText.searchChannels),
                          icon: const Icon(Icons.live_tv_outlined),
                        ),
                        ButtonSegment(
                          value: _ChannelsSearchMode.programs,
                          label: Text(UiText.searchPrograms),
                          icon: const Icon(Icons.event_note_outlined),
                        ),
                      ],
                      selected: {_channelsMode},
                      onSelectionChanged: (value) {
                        _programSearchDebounce?.cancel();
                        _clearActiveSectionSearch();
                        setState(() => _channelsMode = value.first);
                        _search.clear();
                        widget.dependencies.scheduleController.clearSearch();
                        if (value.first == _ChannelsSearchMode.programs) {
                          unawaited(
                            catalog.loadSection(
                              CatalogSection.live,
                              force: false,
                            ),
                          );
                        }
                      },
                    ),
                  ),
                if (catalog.tab != BrowseTab.home &&
                    catalog.tab != BrowseTab.reminders)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _search,
                      builder: (context, value, _) {
                        return TextField(
                          key: const Key('catalog-search'),
                          controller: _search,
                          focusNode: _searchFocus,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: _searchHint(),
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: value.text.isEmpty
                                ? null
                                : IconButton(
                                    key: const Key('catalog-search-clear'),
                                    tooltip: MaterialLocalizations.of(context)
                                        .clearButtonTooltip,
                                    onPressed: _clearSearchField,
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                            filled: true,
                            fillColor: CotasColors.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 0,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(28),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onChanged: (term) {
                            if (_inProgramsMode) {
                              _onProgramSearchChanged(term);
                            }
                          },
                          onSubmitted: _submitSearch,
                        );
                      },
                    ),
                  ),
                if (catalog.homeNetworkIssue ||
                    catalog.searchNetworkIssue ||
                    (catalog.currentSectionState?.networkIssue ?? false))
                  MaterialBanner(
                    content: Text(UiText.networkBanner),
                    actions: [
                      TextButton(
                        onPressed: catalog.retry,
                        child: Text(UiText.retry),
                      ),
                    ],
                  ),
                if (_planExpiryBanner(profile) != null)
                  MaterialBanner(
                    content: Text(_planExpiryBanner(profile)!),
                    actions: [
                      TextButton(
                        onPressed: () => showServiceAccountSheet(
                          context: context,
                          dependencies: widget.dependencies,
                          onSignOut: _confirmSignOut,
                          showCotasServiceTools: true,
                        ),
                        child: Text(UiText.accountProfile),
                      ),
                    ],
                  ),
                Expanded(child: _tabBody()),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tabBody() {
    switch (catalog.tab) {
      case BrowseTab.home:
        return _HomeBody(
          phase: catalog.homePhase,
          feed: catalog.homeFeed,
          message: catalog.homeMessage,
          onRetry: catalog.retry,
          onRefresh: catalog.refreshHome,
          onOpen: _openItem,
        );
      case BrowseTab.search:
        final schedule = widget.dependencies.scheduleController;
        return ListenableBuilder(
          listenable: schedule,
          builder: (context, _) => _GlobalSearchBody(
            phase: catalog.searchPhase,
            query: catalog.globalSearchQuery,
            movies: catalog.searchMovies,
            series: catalog.searchSeries,
            channels: catalog.searchChannels,
            programs: schedule.programHits,
            programsLoading:
                schedule.searchPhase == ScheduleSearchPhase.loading,
            schedule: schedule,
            message: catalog.searchMessage,
            onRetry: catalog.retry,
            onOpen: _openItem,
            onOpenProgram: _openProgramHit,
          ),
        );
      case BrowseTab.movies:
      case BrowseTab.series:
        final state = catalog.currentSectionState!;
        return _SectionBody(
          title: _titleForTab(catalog.tab),
          state: state,
          onRetry: catalog.retry,
          onCategory: _onCategory,
          onLoadMore: catalog.loadMore,
          onOpen: _openItem,
        );
      case BrowseTab.channels:
        if (_channelsMode == _ChannelsSearchMode.programs) {
          final query = _search.text.trim();
          if (query.length >= 2) {
            return ProgramSearchPanel(
              schedule: widget.dependencies.scheduleController,
              onOpenChannel: _openProgramHit,
            );
          }
          final live = catalog.stateFor(CatalogSection.live);
          return TvGuidePanel(
            channels: live.items,
            categories: live.categories,
            catalog: widget.dependencies.catalogRepository,
            schedule: widget.dependencies.scheduleController,
            hasMoreChannels: live.hasMore,
            loadingChannels:
                live.loadingMore || live.phase == CatalogLoadPhase.loading,
            onLoadMoreChannels: catalog.loadMore,
            onOpenChannel: (channel) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChannelDetailPage(
                    channel: channel,
                    catalog: widget.dependencies.catalogRepository,
                    playback: widget.dependencies.playbackController,
                    schedule: widget.dependencies.scheduleController,
                  ),
                ),
              );
            },
          );
        }
        final state = catalog.currentSectionState!;
        return _SectionBody(
          title: _titleForTab(catalog.tab),
          state: state,
          onRetry: catalog.retry,
          onCategory: _onCategory,
          onLoadMore: catalog.loadMore,
          onOpen: _openItem,
        );
      case BrowseTab.reminders:
        return RemindersPage(
          schedule: widget.dependencies.scheduleController,
          embedded: true,
          onOpenChannel: (reminder) {
            _openItem(
              CatalogItem(
                id: reminder.channelId,
                name: reminder.channelName,
                section: CatalogSection.live,
              ),
            );
          },
        );
    }
  }

  String? _planExpiryBanner(UserProfile? profile) {
    final prefs = widget.dependencies.preferencesController.preferences;
    if (!prefs.isNotificationEnabled(NotificationCategory.planExpiry)) {
      return null;
    }
    final expires = profile?.expiresAt;
    if (expires == null) {
      return null;
    }
    final days = expires.toLocal().difference(DateTime.now()).inDays;
    if (days == 1 || (days == 0 && expires.isAfter(DateTime.now()))) {
      return UiText.planExpiryBanner1;
    }
    if (days > 1 && days <= 7) {
      return UiText.planExpiryBanner7;
    }
    return null;
  }

  String _titleForTab(BrowseTab tab) {
    switch (tab) {
      case BrowseTab.home:
        return UiText.tabHome;
      case BrowseTab.search:
        return UiText.tabSearch;
      case BrowseTab.movies:
        return UiText.catalogVod;
      case BrowseTab.series:
        return UiText.catalogSeries;
      case BrowseTab.channels:
        return UiText.catalogLive;
      case BrowseTab.reminders:
        return UiText.myReminders;
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: CotasColors.surfaceHigh,
          title: Text(UiText.confirmSignOutTitle),
          content: Text(UiText.confirmSignOutBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(UiText.cancel),
            ),
            FilledButton(
              key: const Key('logout-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(UiText.signOut),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }
    catalog.reset();
    widget.dependencies.playbackController.clear();
    await session.logout();
    await widget.dependencies.googleIdentity.signOut();
  }

  void _openItem(CatalogItem item) {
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
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.profile,
    required this.unreadNotifications,
    required this.onOpenMenu,
    required this.onOpenNotifications,
    required this.onOpenAccount,
  });

  final UserProfile? profile;
  final int unreadNotifications;
  final VoidCallback onOpenMenu;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenAccount;

  @override
  Widget build(BuildContext context) {
    final username = profile?.username;
    final photo = profile?.photoUrl?.trim();
    final hasPhoto = photo != null && photo.isNotEmpty;
    final badge = unreadNotifications > 99 ? '99+' : '$unreadNotifications';
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
      child: Row(
        children: [
          IconButton(
            key: const Key('catalog-menu'),
            tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
            onPressed: onOpenMenu,
            icon: const Icon(Icons.menu_rounded),
          ),
          Image.asset(
            'assets/branding/logo_cotas.png',
            height: 37,
            errorBuilder: (_, _, _) => Text(
              UiText.appName,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const Spacer(),
          IconButton(
            key: const Key('notifications-bell'),
            tooltip: UiText.notificationsTitle,
            onPressed: onOpenNotifications,
            icon: Badge(
              isLabelVisible: unreadNotifications > 0,
              label: Text(badge, style: const TextStyle(fontSize: 10)),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            key: const Key('account-menu'),
            tooltip: UiText.accountMenu,
            onPressed: onOpenAccount,
            icon: CircleAvatar(
              radius: 18,
              backgroundColor: CotasColors.primaryContainer,
              backgroundImage: hasPhoto ? NetworkImage(photo) : null,
              child: hasPhoto
                  ? null
                  : Text(
                      (username == null || username.isEmpty)
                          ? 'C'
                          : username.substring(0, 1).toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({
    required this.phase,
    required this.feed,
    required this.message,
    required this.onRetry,
    required this.onRefresh,
    required this.onOpen,
  });

  final CatalogLoadPhase phase;
  final HomeFeed feed;
  final String? message;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final ValueChanged<CatalogItem> onOpen;

  Widget _refreshable(Widget child) {
    return RefreshIndicator(
      key: const Key('home-refresh'),
      color: CotasColors.brandBlue,
      onRefresh: onRefresh,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    switch (phase) {
      case CatalogLoadPhase.idle:
      case CatalogLoadPhase.loading:
        // Durante un pull-to-refresh se conserva el feed visible.
        if (!feed.isEmpty) {
          return _refreshable(_feedList());
        }
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(key: Key('catalog-loading')),
              const SizedBox(height: 16),
              Text(UiText.homePreparing),
            ],
          ),
        );
      case CatalogLoadPhase.failure:
        return _ErrorPane(message: message, onRetry: onRetry);
      case CatalogLoadPhase.ready:
        if (feed.isEmpty) {
          return _refreshable(
            ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: 320,
                  child: Center(
                    child: Text(
                      UiText.catalogEmpty,
                      key: const Key('catalog-empty'),
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        return _refreshable(_feedList());
    }
  }

  Widget _feedList() {
    final hasHero = feed.heroes.isNotEmpty;
    final itemCount = (hasHero ? 1 : 0) + feed.rails.length;
    return ListView.builder(
      key: const Key('home-feed'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 28),
      // Evita montar demasiados posters fuera de pantalla a la vez.
      scrollCacheExtent: const ScrollCacheExtent.pixels(280),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (hasHero && index == 0) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HomeHeroCarousel(items: feed.heroes, onPlay: onOpen),
              const SizedBox(height: 8),
            ],
          );
        }
        final railIndex = hasHero ? index - 1 : index;
        return _ContentRail(rail: feed.rails[railIndex], onOpen: onOpen);
      },
    );
  }
}

class _ContentRail extends StatelessWidget {
  const _ContentRail({required this.rail, required this.onOpen});

  final HomeRail rail;
  final ValueChanged<CatalogItem> onOpen;

  @override
  Widget build(BuildContext context) {
    final isLive = rail.section == CatalogSection.live;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(
              rail.title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          SizedBox(
            height: isLive ? 128 : 210,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollCacheExtent: const ScrollCacheExtent.pixels(220),
              itemCount: rail.items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final item = rail.items[index];
                return _RailCard(
                  item: item,
                  width: isLive ? 168 : 124,
                  onOpen: () => onOpen(item),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RailCard extends StatelessWidget {
  const _RailCard({
    required this.item,
    required this.width,
    required this.onOpen,
  });

  final CatalogItem item;
  final double width;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: item.name,
      child: InkWell(
        key: Key('catalog-item-${item.id}'),
        onTap: onOpen,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CatalogPoster(imageUrl: item.imageUrl),
                      if (item.isNew)
                        const Positioned(
                          top: 0,
                          right: 0,
                          child: NuevoBadge(size: 64),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlobalSearchBody extends StatelessWidget {
  const _GlobalSearchBody({
    required this.phase,
    required this.query,
    required this.movies,
    required this.series,
    required this.channels,
    required this.programs,
    required this.programsLoading,
    required this.schedule,
    required this.message,
    required this.onRetry,
    required this.onOpen,
    required this.onOpenProgram,
  });

  final CatalogLoadPhase phase;
  final String query;
  final List<CatalogItem> movies;
  final List<CatalogItem> series;
  final List<CatalogItem> channels;
  final List<EpgProgramHit> programs;
  final bool programsLoading;
  final ScheduleController schedule;
  final String? message;
  final VoidCallback onRetry;
  final ValueChanged<CatalogItem> onOpen;
  final ValueChanged<EpgProgramHit> onOpenProgram;

  @override
  Widget build(BuildContext context) {
    switch (phase) {
      case CatalogLoadPhase.idle:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              UiText.catalogSearchEmptyPrompt,
              key: const Key('search-prompt'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: CotasColors.onSurfaceVariant),
            ),
          ),
        );
      case CatalogLoadPhase.loading:
        return const Center(
          child: CircularProgressIndicator(key: Key('catalog-loading')),
        );
      case CatalogLoadPhase.failure:
        return _ErrorPane(message: message, onRetry: onRetry);
      case CatalogLoadPhase.ready:
        if (query.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                UiText.catalogSearchEmptyPrompt,
                key: const Key('search-prompt'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: CotasColors.onSurfaceVariant),
              ),
            ),
          );
        }
        final total =
            movies.length + series.length + channels.length + programs.length;
        if (total == 0 && !programsLoading) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                UiText.catalogSearchNoResults,
                key: const Key('search-empty'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: CotasColors.onSurfaceVariant),
              ),
            ),
          );
        }
        return ListView(
          key: const Key('search-results'),
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Text(
                '$total ${UiText.catalogResults}',
                style: const TextStyle(
                  color: CotasColors.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ),
            if (movies.isNotEmpty)
              _SearchRail(
                title: UiText.catalogSearchMovies,
                items: movies,
                onOpen: onOpen,
              ),
            if (series.isNotEmpty)
              _SearchRail(
                title: UiText.catalogSearchSeries,
                items: series,
                onOpen: onOpen,
              ),
            if (channels.isNotEmpty)
              _SearchRail(
                title: UiText.catalogSearchChannels,
                items: channels,
                wide: true,
                onOpen: onOpen,
              ),
            if (programsLoading || programs.isNotEmpty)
              _ProgramsSection(
                hits: programs,
                loading: programsLoading,
                schedule: schedule,
                onOpen: onOpenProgram,
              ),
          ],
        );
    }
  }
}

/// Programas de la guía (EPG) que coinciden con la búsqueda global.
class _ProgramsSection extends StatelessWidget {
  const _ProgramsSection({
    required this.hits,
    required this.loading,
    required this.schedule,
    required this.onOpen,
  });

  final List<EpgProgramHit> hits;
  final bool loading;
  final ScheduleController schedule;
  final ValueChanged<EpgProgramHit> onOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('search-programs'),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    UiText.catalogSearchProgramsSection,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (loading)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
          for (final hit in hits)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ProgramHitTile(
                key: Key('search-program-${hit.programId}'),
                hit: hit,
                schedule: schedule,
                onOpenChannel: onOpen,
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchRail extends StatelessWidget {
  const _SearchRail({
    required this.title,
    required this.items,
    required this.onOpen,
    this.wide = false,
  });

  final String title;
  final List<CatalogItem> items;
  final ValueChanged<CatalogItem> onOpen;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          SizedBox(
            height: wide ? 128 : 210,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                return _RailCard(
                  item: item,
                  width: wide ? 168 : 124,
                  onOpen: () => onOpen(item),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionBody extends StatelessWidget {
  const _SectionBody({
    required this.title,
    required this.state,
    required this.onRetry,
    required this.onCategory,
    required this.onLoadMore,
    required this.onOpen,
  });

  final String title;
  final CatalogSectionState state;
  final VoidCallback onRetry;
  final ValueChanged<String?> onCategory;
  final VoidCallback onLoadMore;
  final ValueChanged<CatalogItem> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _CategoryChip(
                label: UiText.catalogAll,
                selected: state.selectedCategoryId == null,
                onTap: () => onCategory(null),
              ),
              ...state.categories.map(
                (category) => _CategoryChip(
                  label: category.name,
                  selected: state.selectedCategoryId == category.id,
                  onTap: () => onCategory(category.id),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              if (state.phase == CatalogLoadPhase.ready)
                Text(
                  '${state.total} ${UiText.catalogResults}',
                  style: const TextStyle(
                    color: CotasColors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
        Expanded(child: _sectionContent()),
      ],
    );
  }

  Widget _sectionContent() {
    switch (state.phase) {
      case CatalogLoadPhase.idle:
      case CatalogLoadPhase.loading:
        return const Center(
          child: CircularProgressIndicator(key: Key('catalog-loading')),
        );
      case CatalogLoadPhase.failure:
        return _ErrorPane(message: state.message, onRetry: onRetry);
      case CatalogLoadPhase.ready:
        if (state.items.isEmpty) {
          return Center(
            child: Text(UiText.catalogEmpty, key: const Key('catalog-empty')),
          );
        }
        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.metrics.pixels >
                notification.metrics.maxScrollExtent - 240) {
              onLoadMore();
            }
            return false;
          },
          child: GridView.builder(
            key: const Key('catalog-grid'),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            scrollCacheExtent: const ScrollCacheExtent.pixels(320),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.62,
            ),
            itemCount: state.items.length + (state.loadingMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= state.items.length) {
                return const Center(child: CircularProgressIndicator());
              }
              final item = state.items[index];
              return _PosterTile(item: item, onOpen: () => onOpen(item));
            },
          ),
        );
    }
  }
}

class _PosterTile extends StatelessWidget {
  const _PosterTile({required this.item, required this.onOpen});

  final CatalogItem item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: item.name,
      child: Material(
        color: CotasColors.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('catalog-item-${item.id}'),
          onTap: onOpen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CatalogPoster(
                      imageUrl: item.imageUrl,
                      borderRadius: BorderRadius.zero,
                    ),
                    if (item.isNew)
                      const Positioned(
                        top: 0,
                        right: 0,
                        child: NuevoBadge(size: 72),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                child: Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: CotasColors.primaryContainer,
        labelStyle: TextStyle(
          color: selected ? Colors.white : CotasColors.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
        backgroundColor: CotasColors.surface,
        side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        showCheckmark: false,
      ),
    );
  }
}

class _ErrorPane extends StatelessWidget {
  const _ErrorPane({required this.message, required this.onRetry});

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message ?? UiText.catalogError, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('catalog-retry'),
              onPressed: onRetry,
              child: Text(UiText.retry),
            ),
          ],
        ),
      ),
    );
  }
}
