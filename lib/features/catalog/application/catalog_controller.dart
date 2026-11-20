import 'dart:async';

import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_image_cache.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_new_badge_store.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_repository.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_snapshot_store.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:flutter/foundation.dart';

enum CatalogLoadPhase { idle, loading, ready, failure }

final class CatalogSectionState {
  CatalogSectionState({
    this.phase = CatalogLoadPhase.idle,
    this.categories = const [],
    this.items = const [],
    this.selectedCategoryId,
    this.search = '',
    this.page = 0,
    this.totalPages = 0,
    this.total = 0,
    this.loadingMore = false,
    this.message,
    this.networkIssue = false,
    this.sessionExpired = false,
  });

  CatalogLoadPhase phase;
  List<CatalogCategory> categories;
  List<CatalogItem> items;
  String? selectedCategoryId;
  String search;
  int page;
  int totalPages;
  int total;
  bool loadingMore;
  String? message;
  bool networkIssue;
  bool sessionExpired;

  bool get hasMore => page > 0 && page < totalPages;
}

final class CatalogController extends ChangeNotifier {
  CatalogController(
    this._repository, {
    CatalogSnapshotStore? snapshotStore,
    CatalogNewBadgeStore? newBadgeStore,
    DateTime Function()? now,
    this.prefetchBudget,
  }) : _now = now ?? DateTime.now,
       _snapshots = snapshotStore ?? CatalogSnapshotStore(),
       _newBadges = newBadgeStore ?? CatalogNewBadgeStore(now: now);

  /// Recorta la precarga de imágenes según el perfil. Null conserva el límite.
  final int Function(int requested)? prefetchBudget;

  int _prefetch(int requested) {
    final budget = prefetchBudget?.call(requested) ?? requested;
    if (budget < 1) {
      return 1;
    }
    return budget > requested ? requested : budget;
  }

  final CatalogRepository _repository;
  final DateTime Function() _now;
  final CatalogSnapshotStore _snapshots;
  final CatalogNewBadgeStore _newBadges;
  BrowseTab tab = BrowseTab.home;
  CatalogLoadPhase homePhase = CatalogLoadPhase.idle;
  HomeFeed homeFeed = const HomeFeed();
  String? homeMessage;
  bool homeNetworkIssue = false;
  bool warming = false;

  final Map<CatalogSection, CatalogSectionState> _states = {
    for (final value in CatalogSection.values) value: CatalogSectionState(),
  };
  final Map<CatalogSection, List<CatalogItem>> _announcedHomeItems = {};

  String globalSearchQuery = '';
  CatalogLoadPhase searchPhase = CatalogLoadPhase.idle;
  List<CatalogItem> searchMovies = const [];
  List<CatalogItem> searchSeries = const [];
  List<CatalogItem> searchChannels = const [];
  String? searchMessage;
  bool searchNetworkIssue = false;
  Object? _searchInFlight;

  CatalogSectionState stateFor(CatalogSection section) => _states[section]!;

  CatalogSection? get activeSection {
    switch (tab) {
      case BrowseTab.home:
      case BrowseTab.search:
      case BrowseTab.reminders:
        return null;
      case BrowseTab.movies:
        return CatalogSection.vod;
      case BrowseTab.series:
        return CatalogSection.series;
      case BrowseTab.channels:
        return CatalogSection.live;
    }
  }

  int get searchResultCount =>
      searchMovies.length + searchSeries.length + searchChannels.length;

  bool get searchHasResults => searchResultCount > 0;

  CatalogSectionState? get currentSectionState {
    final section = activeSection;
    return section == null ? null : _states[section];
  }

  /// Carga Home: caché local → primer paint; red en paralelo; enriquecimiento en background.
  Future<void> open() async {
    if (warming) {
      return;
    }
    if (homePhase == CatalogLoadPhase.ready && !homeFeed.isEmpty) {
      unawaited(_enrichHomeInBackground());
      return;
    }
    warming = true;
    homePhase = CatalogLoadPhase.loading;
    notifyListeners();

    // Caché en paralelo (no bloquea la red si SharedPreferences tarda).
    unawaited(_hydrateHomeFromCache());

    try {
      // VOD + series + live en paralelo (3 round-trips a la vez).
      await Future.wait([
        _loadSectionData(CatalogSection.vod, force: true, itemLimit: 20),
        _loadSectionData(CatalogSection.series, force: true, itemLimit: 20),
        _loadSectionData(CatalogSection.live, force: true, itemLimit: 20),
      ]);
      _buildHomeFeedQuick();
      if (homeFeed.isEmpty &&
          _states.values.every(
            (state) =>
                state.phase == CatalogLoadPhase.failure ||
                state.phase == CatalogLoadPhase.idle,
          )) {
        final failed = _states[CatalogSection.vod]!;
        homePhase = CatalogLoadPhase.failure;
        homeMessage = failed.message ?? 'No se pudo cargar el catálogo.';
        homeNetworkIssue = failed.networkIssue;
      } else {
        homePhase = CatalogLoadPhase.ready;
        homeMessage = null;
        homeNetworkIssue = false;
        unawaited(CatalogImageCache.prefetch(_collectImageUrls(), limit: _prefetch(36)));
        unawaited(_snapshots.writeHome(homeFeed));
      }
    } on NetworkFailure catch (error) {
      if (homeFeed.isEmpty) {
        homePhase = CatalogLoadPhase.failure;
        homeMessage = error.userMessage;
        homeNetworkIssue = true;
      }
    } on AppFailure catch (error) {
      if (homeFeed.isEmpty) {
        homePhase = CatalogLoadPhase.failure;
        homeMessage = error.userMessage;
        homeNetworkIssue = false;
      }
    } finally {
      warming = false;
      notifyListeners();
      if (homePhase == CatalogLoadPhase.ready) {
        unawaited(_enrichHomeInBackground());
      }
    }
  }

  Future<void> _hydrateHomeFromCache() async {
    final cached = await _snapshots.readHome();
    if (cached == null || cached.isEmpty) {
      return;
    }
    await _newBadges.ensureLoaded();
    // Solo aplica si la red aún no pintó.
    if (homePhase == CatalogLoadPhase.loading && homeFeed.isEmpty) {
      homeFeed = HomeFeed(
        heroes: cached.heroes.map(_markNewBadge).toList(growable: false),
        rails: cached.rails
            .map(
              (rail) => HomeRail(
                id: rail.id,
                title: rail.title,
                section: rail.section,
                items: rail.items.map(_markNewBadge).toList(growable: false),
              ),
            )
            .toList(growable: false),
      );
      homePhase = CatalogLoadPhase.ready;
      homeMessage = null;
      homeNetworkIssue = false;
      notifyListeners();
      unawaited(CatalogImageCache.prefetch(_collectImageUrls(), limit: _prefetch(32)));
    }
  }

  Future<void> _enrichHomeInBackground() async {
    try {
      await Future.wait([
        _ensureHomeSection(CatalogSection.series, itemLimit: 24),
        _ensureHomeSection(CatalogSection.live, itemLimit: 24),
        _ensureHomeSection(CatalogSection.vod, itemLimit: 24),
      ]);
      await _buildHomeFeed(includeCategoryRails: true);
      notifyListeners();
      unawaited(_snapshots.writeHome(homeFeed));
      unawaited(CatalogImageCache.prefetch(_collectImageUrls(), limit: _prefetch(64)));
    } catch (_) {
      // El home ya es usable.
    }
  }

  /// Recarga el home (pull-to-refresh) sin perder filtros de otras pestañas.
  Future<void> refreshHome() async {
    if (warming) {
      return;
    }
    warming = true;
    homePhase = CatalogLoadPhase.loading;
    notifyListeners();
    try {
      await Future.wait([
        _loadUnfiltered(CatalogSection.vod, itemLimit: 24),
        _loadUnfiltered(CatalogSection.series, itemLimit: 24),
        _loadUnfiltered(CatalogSection.live, itemLimit: 24),
      ]);
      await _buildHomeFeed(includeCategoryRails: true);
      homePhase = CatalogLoadPhase.ready;
      homeMessage = null;
      homeNetworkIssue = false;
      unawaited(CatalogImageCache.prefetch(_collectImageUrls(), limit: _prefetch(48)));
    } on NetworkFailure catch (error) {
      homePhase = CatalogLoadPhase.failure;
      homeMessage = error.userMessage;
      homeNetworkIssue = true;
    } on AppFailure catch (error) {
      homePhase = CatalogLoadPhase.failure;
      homeMessage = error.userMessage;
      homeNetworkIssue = false;
    } finally {
      warming = false;
      notifyListeners();
    }
  }

  void selectTab(BrowseTab next) {
    if (tab == next) {
      return;
    }
    // Al salir de una sección, limpia búsqueda residual para no dejar
    // "Todas" vacío tras buscar (p. ej. series).
    final previous = activeSection;
    if (previous != null && next != tab) {
      final prevState = _states[previous]!;
      if (prevState.search.isNotEmpty &&
          (next == BrowseTab.home ||
              next == BrowseTab.movies ||
              next == BrowseTab.series ||
              next == BrowseTab.channels)) {
        // No limpia al cambiar entre secciones con buscador propio;
        // sí limpia al ir a home/reminders.
      }
    }
    tab = next;
    notifyListeners();
    if (next == BrowseTab.home) {
      if (homePhase == CatalogLoadPhase.idle ||
          homePhase == CatalogLoadPhase.failure) {
        open();
      }
      return;
    }
    if (next == BrowseTab.search || next == BrowseTab.reminders) {
      return;
    }
    final section = activeSection;
    if (section == null) {
      return;
    }
    final state = _states[section]!;
    if (state.phase == CatalogLoadPhase.idle ||
        state.phase == CatalogLoadPhase.failure ||
        (state.search.isNotEmpty && state.items.isEmpty)) {
      // Si quedó una búsqueda vacía, resetear a "Todas".
      if (state.search.isNotEmpty && state.items.isEmpty) {
        state.search = '';
        state.selectedCategoryId = null;
      }
      loadSection(section, force: true);
    }
  }

  Future<void> selectCategory(String? categoryId) async {
    final section = activeSection;
    if (section == null) {
      return;
    }
    final state = _states[section]!;
    state.selectedCategoryId = categoryId;
    // Cambiar de categoría limpia el término de búsqueda (el campo de texto
    // también se vacía) para no combinar filtros ni dejar el listado vacío.
    state.search = '';
    notifyListeners();
    await loadSection(section, force: true);
  }

  /// Búsqueda solo dentro de la sección activa (películas / series / canales).
  Future<void> search(String term) async {
    if (tab == BrowseTab.search) {
      await searchAll(term);
      return;
    }
    final section = activeSection;
    if (section == null) {
      return;
    }
    final state = _states[section]!;
    state.search = term.trim();
    if (state.search.isEmpty) {
      state.selectedCategoryId = null;
    }
    notifyListeners();
    await loadSection(section, force: true);
  }

  /// Limpia búsqueda y categoría de la sección activa (p. ej. al cerrar el campo).
  Future<void> clearSectionFilters() async {
    final section = activeSection;
    if (section == null) {
      return;
    }
    final state = _states[section]!;
    if (state.search.isEmpty && state.selectedCategoryId == null) {
      return;
    }
    state.search = '';
    state.selectedCategoryId = null;
    notifyListeners();
    await loadSection(section, force: true);
  }

  /// Búsqueda general: películas + series + canales a la vez.
  Future<void> searchAll(String term) async {
    final query = term.trim();
    globalSearchQuery = query;
    tab = BrowseTab.search;
    final token = Object();
    _searchInFlight = token;
    if (query.isEmpty) {
      searchMovies = const [];
      searchSeries = const [];
      searchChannels = const [];
      searchPhase = CatalogLoadPhase.ready;
      searchMessage = null;
      searchNetworkIssue = false;
      notifyListeners();
      return;
    }
    searchPhase = CatalogLoadPhase.loading;
    searchMessage = null;
    searchNetworkIssue = false;
    notifyListeners();
    try {
      final pages = await Future.wait([
        _repository.items(
          CatalogSection.vod,
          query: CatalogQuery(page: 1, limit: 24, search: query),
        ),
        _repository.items(
          CatalogSection.series,
          query: CatalogQuery(page: 1, limit: 24, search: query),
        ),
        _repository.items(
          CatalogSection.live,
          query: CatalogQuery(page: 1, limit: 24, search: query),
        ),
      ]);
      if (!identical(_searchInFlight, token)) {
        return;
      }
      searchMovies = pages[0].items;
      searchSeries = pages[1].items;
      searchChannels = pages[2].items;
      searchPhase = CatalogLoadPhase.ready;
      searchMessage = null;
      searchNetworkIssue = false;
      CatalogImageCache.prefetch([
        ...searchMovies.map((item) => item.imageUrl),
        ...searchSeries.map((item) => item.imageUrl),
        ...searchChannels.map((item) => item.imageUrl),
      ], limit: _prefetch(32));
    } on NetworkFailure catch (error) {
      if (!identical(_searchInFlight, token)) {
        return;
      }
      searchPhase = CatalogLoadPhase.failure;
      searchMessage = error.userMessage;
      searchNetworkIssue = true;
    } on AppFailure catch (error) {
      if (!identical(_searchInFlight, token)) {
        return;
      }
      searchPhase = CatalogLoadPhase.failure;
      searchMessage = error.userMessage;
      searchNetworkIssue = false;
    }
    notifyListeners();
  }

  Future<void> retry() async {
    if (tab == BrowseTab.home) {
      await open();
      return;
    }
    if (tab == BrowseTab.search) {
      await searchAll(globalSearchQuery);
      return;
    }
    final section = activeSection;
    if (section != null) {
      await loadSection(section, force: true);
    }
  }

  Future<void> loadMore() async {
    final section = activeSection;
    if (section == null) {
      return;
    }
    final state = _states[section]!;
    if (!state.hasMore ||
        state.loadingMore ||
        state.phase != CatalogLoadPhase.ready) {
      return;
    }
    state.loadingMore = true;
    notifyListeners();
    try {
      final page = await _repository.items(
        section,
        query: CatalogQuery(
          page: state.page + 1,
          categoryId: state.selectedCategoryId,
          search: state.search.isEmpty ? null : state.search,
        ),
      );
      state.items = _newestFirst([
        ...state.items,
        ...page.items.map(_markNewBadge),
      ], state);
      state.page = page.page;
      state.totalPages = page.totalPages;
      state.total = page.total;
      state.loadingMore = false;
      state.message = null;
      CatalogImageCache.prefetch(
        page.items.map((item) => item.imageUrl),
        limit: _prefetch(24),
      );
    } on AppFailure catch (error) {
      state.loadingMore = false;
      state.message = error.userMessage;
    }
    notifyListeners();
  }

  Future<void> loadSection(CatalogSection target, {required bool force}) async {
    await _loadSectionData(target, force: force);
    if (target == CatalogSection.vod) {
      await _applyNewBadges();
    }
    notifyListeners();
  }

  Future<void> _loadSectionData(
    CatalogSection target, {
    required bool force,
    int itemLimit = 24,
  }) async {
    final state = _states[target]!;
    if (!force &&
        (state.phase == CatalogLoadPhase.loading ||
            state.phase == CatalogLoadPhase.ready)) {
      return;
    }
    state.phase = CatalogLoadPhase.loading;
    state.message = null;
    try {
      final results = await Future.wait([
        _repository.categories(target),
        _repository.items(
          target,
          query: CatalogQuery(
            page: 1,
            limit: itemLimit.clamp(1, 50),
            categoryId: state.selectedCategoryId,
            search: state.search.isEmpty ? null : state.search,
          ),
        ),
      ]);
      final categories = results[0] as CatalogPage<CatalogCategory>;
      final page = results[1] as CatalogPage<CatalogItem>;
      state.categories = categories.items;
      state.items = _newestFirst(page.items, state);
      state.page = page.page;
      state.totalPages = page.totalPages;
      state.total = page.total;
      state.loadingMore = false;
      state.phase = CatalogLoadPhase.ready;
      state.message = null;
      state.networkIssue = false;
      state.sessionExpired = false;
    } on MissingSessionFailure catch (error) {
      state.phase = CatalogLoadPhase.failure;
      state.message = error.userMessage;
      state.sessionExpired = true;
      state.networkIssue = false;
    } on ApiFailure catch (error) {
      state.phase = CatalogLoadPhase.failure;
      state.sessionExpired = error.statusCode == 401;
      state.networkIssue = false;
      state.message = state.sessionExpired
          ? 'La sesión expiró. Vuelva a entrar.'
          : error.userMessage;
    } on NetworkFailure catch (error) {
      state.phase = CatalogLoadPhase.failure;
      state.message = error.userMessage;
      state.networkIssue = true;
      state.sessionExpired = false;
    } on AppFailure catch (error) {
      state.phase = CatalogLoadPhase.failure;
      state.message = error.userMessage;
      state.networkIssue = false;
      state.sessionExpired = false;
    }
  }

  /// Carga sin filtros para armar el home; no toca search/categoría del usuario.
  Future<void> _loadUnfiltered(
    CatalogSection target, {
    int itemLimit = 24,
  }) async {
    final state = _states[target]!;
    final hadFilter =
        state.search.isNotEmpty || state.selectedCategoryId != null;
    final savedSearch = state.search;
    final savedCategory = state.selectedCategoryId;
    try {
      final results = await Future.wait([
        _repository.categories(target),
        _repository.items(
          target,
          query: CatalogQuery(page: 1, limit: itemLimit.clamp(1, 50)),
        ),
      ]);
      final categories = results[0] as CatalogPage<CatalogCategory>;
      final page = results[1] as CatalogPage<CatalogItem>;
      state.categories = categories.items;
      if (!hadFilter) {
        state.items = _newestFirst(page.items, state);
        state.page = page.page;
        state.totalPages = page.totalPages;
        state.total = page.total;
        state.phase = CatalogLoadPhase.ready;
        state.message = null;
        state.networkIssue = false;
        state.sessionExpired = false;
      } else {
        // Conserva categorías para chips; deja ítems filtrados intactos.
        _homeSnapshots[target] = page.items;
      }
    } on AppFailure {
      // Home degrada con lo que ya haya.
    } finally {
      state.search = savedSearch;
      state.selectedCategoryId = savedCategory;
    }
  }

  final Map<CatalogSection, List<CatalogItem>> _homeSnapshots = {};

  Future<void> _ensureHomeSection(
    CatalogSection target, {
    int itemLimit = 24,
  }) async {
    final state = _states[target]!;
    if (state.search.isNotEmpty || state.selectedCategoryId != null) {
      await _loadUnfiltered(target, itemLimit: itemLimit);
      return;
    }
    if (state.phase != CatalogLoadPhase.ready || state.items.isEmpty) {
      await _loadSectionData(target, force: true, itemLimit: itemLimit);
    }
  }

  List<CatalogItem> _newestFirst(
    List<CatalogItem> items,
    CatalogSectionState state,
  ) {
    if (state.selectedCategoryId != null || state.search.isNotEmpty) {
      return items;
    }
    final sorted = items.toList(growable: true);
    sorted.sort((a, b) {
      final left = a.addedAt;
      final right = b.addedAt;
      if (left == null && right == null) {
        return 0;
      }
      if (left == null) {
        return 1;
      }
      if (right == null) {
        return -1;
      }
      return right.compareTo(left);
    });
    return sorted;
  }

  CatalogItem _preferPoster(CatalogItem item, CatalogItem? fallback) {
    if (item.hasPoster || fallback == null || !fallback.hasPoster) {
      return item;
    }
    return item.copyWith(
      imageUrl: fallback.imageUrl,
      categoryId: item.categoryId ?? fallback.categoryId,
      rating: item.rating ?? fallback.rating,
      year: item.year ?? fallback.year,
      addedAt: item.addedAt ?? fallback.addedAt,
    );
  }

  List<CatalogItem> _itemsForHome(CatalogSection section) {
    final snap = _homeSnapshots[section];
    final catalogItems = snap != null && snap.isNotEmpty
        ? snap
        : _states[section]!.items;
    final announced = _announcedHomeItems[section] ?? const <CatalogItem>[];
    if (announced.isEmpty) {
      return catalogItems;
    }
    final seen = <String>{};
    final byId = {for (final item in catalogItems) item.id: item};
    return [
      for (final item in announced) _preferPoster(item, byId[item.id]),
      ...catalogItems,
    ].where((item) => seen.add(item.id)).toList(growable: false);
  }

  bool _isFreshHomeItem(CatalogItem item) {
    final announced = _announcedHomeItems[item.section];
    if (announced != null && announced.any((other) => other.id == item.id)) {
      return true;
    }
    if (item.section == CatalogSection.vod && item.isNew) {
      return true;
    }
    final addedAt = item.addedAt;
    if (addedAt == null) {
      return false;
    }
    final age = _now().toUtc().difference(addedAt.toUtc());
    return !age.isNegative && age <= CatalogNewBadgeStore.window;
  }

  void _buildHomeFeedQuick() {
    homeFeed = HomeFeed(heroes: _pickHeroes(), rails: _featuredRails());
    unawaited(_applyNewBadges());
  }

  Future<void> _buildHomeFeed({bool includeCategoryRails = false}) async {
    final announcements = await _loadHomeAnnouncements();
    _announcedHomeItems
      ..clear()
      ..addAll(_itemsFromAnnouncements(announcements));
    final rails = _featuredRails();
    if (includeCategoryRails) {
      final liveCats = _states[CatalogSection.live]!.categories.take(2);
      final extra = await Future.wait([
        _mixedGenreRails(),
        _categoryRails(CatalogSection.live, liveCats),
      ]);
      rails.addAll(extra[0]);
      rails.addAll(extra[1]);
    }
    homeFeed = HomeFeed(heroes: _pickHeroes(), rails: rails);
    await _applyNewBadges(announcements: announcements);
  }

  Future<List<CatalogAnnouncement>> _loadHomeAnnouncements() async {
    try {
      return await _repository.announcements(limit: 50);
    } on Object {
      return const [];
    }
  }

  Map<CatalogSection, List<CatalogItem>> _itemsFromAnnouncements(
    List<CatalogAnnouncement> announcements,
  ) {
    final items = <CatalogSection, List<CatalogItem>>{};
    for (final announcement in announcements) {
      final section = switch (announcement.announcementType) {
        CatalogAnnouncementType.movie => CatalogSection.vod,
        CatalogAnnouncementType.series => CatalogSection.series,
        CatalogAnnouncementType.episode || null => null,
      };
      final id = announcement.contentId.trim();
      final name = announcement.title?.trim() ?? '';
      if (section == null || id.isEmpty || name.isEmpty) {
        continue;
      }
      items
          .putIfAbsent(section, () => <CatalogItem>[])
          .add(
            CatalogItem(
              id: id,
              name: name,
              section: section,
              imageUrl: announcement.posterUrl,
              addedAt: announcement.publishedAt ?? announcement.createdAt,
            ),
          );
    }
    return items;
  }

  Future<void> _applyNewBadges({
    List<CatalogAnnouncement>? announcements,
  }) async {
    try {
      await _newBadges.ensureLoaded();
      final catalogAnnouncements =
          announcements ?? await _loadHomeAnnouncements();
      final movieIds = <String>{
        for (final item in homeFeed.heroes)
          if (item.section == CatalogSection.vod) item.id,
        for (final rail in homeFeed.rails)
          for (final item in rail.items)
            if (item.section == CatalogSection.vod) item.id,
        for (final item in _itemsForHome(CatalogSection.vod)) item.id,
        for (final item in _states[CatalogSection.vod]!.items) item.id,
        for (final item in _homeSnapshots[CatalogSection.vod] ?? const [])
          item.id,
      };
      final times = <String, DateTime>{
        for (final item in catalogAnnouncements)
          if (item.announcementType == CatalogAnnouncementType.movie)
            item.contentId: item.publishedAt ?? item.createdAt,
      };
      await _newBadges.applyAnnouncementTimes(times);
      await _newBadges.syncVisibleIds(movieIds);

      homeFeed = HomeFeed(
        heroes: homeFeed.heroes.map(_markNewBadge).toList(growable: false),
        rails: homeFeed.rails
            .map(
              (rail) => HomeRail(
                id: rail.id,
                title: rail.title,
                section: rail.section,
                items: rail.items.map(_markNewBadge).toList(growable: false),
              ),
            )
            .toList(growable: false),
      );
      for (final state in _states.values) {
        state.items = state.items.map(_markNewBadge).toList(growable: false);
      }
      for (final section in _homeSnapshots.keys.toList(growable: false)) {
        _homeSnapshots[section] = _homeSnapshots[section]!
            .map(_markNewBadge)
            .toList(growable: false);
      }
      searchMovies = searchMovies.map(_markNewBadge).toList(growable: false);
      searchSeries = searchSeries.map(_markNewBadge).toList(growable: false);
      searchChannels = searchChannels
          .map(_markNewBadge)
          .toList(growable: false);
      homeFeed = HomeFeed(heroes: homeFeed.heroes, rails: _featuredRails());
      notifyListeners();
      unawaited(_fillMissingPosters());
    } on Object {
      // Badge best-effort.
    }
  }

  Future<void> _fillMissingPosters() async {
    final pending = <CatalogItem>[];
    void collect(CatalogItem item) {
      if (item.hasPoster || item.section == CatalogSection.live) {
        return;
      }
      if (pending.any(
        (other) => other.id == item.id && other.section == item.section,
      )) {
        return;
      }
      if (pending.length >= 16) {
        return;
      }
      pending.add(item);
    }

    for (final rail in homeFeed.rails) {
      for (final item in rail.items) {
        collect(item);
      }
    }
    for (final item in homeFeed.heroes) {
      collect(item);
    }
    for (final item in _states[CatalogSection.vod]?.items ?? const []) {
      collect(item);
    }
    for (final item in _states[CatalogSection.series]?.items ?? const []) {
      collect(item);
    }
    if (pending.isEmpty) {
      return;
    }

    final found = <String, String>{};
    await Future.wait(
      pending.map((item) async {
        try {
          final details = await _repository.details(item);
          final poster = details.posterUrl?.trim();
          if (poster != null && poster.isNotEmpty) {
            found['${item.section.name}:${item.id}'] = poster;
          }
        } on Object {
          // La ficha puede tardar; el listado se completa en el siguiente refresh.
        }
      }),
    );
    if (found.isEmpty) {
      return;
    }

    CatalogItem patch(CatalogItem item) {
      final poster = found['${item.section.name}:${item.id}'];
      if (poster == null || item.hasPoster) {
        return item;
      }
      return item.copyWith(imageUrl: poster);
    }

    homeFeed = HomeFeed(
      heroes: homeFeed.heroes.map(patch).toList(growable: false),
      rails: [
        for (final rail in homeFeed.rails)
          HomeRail(
            id: rail.id,
            title: rail.title,
            section: rail.section,
            items: rail.items.map(patch).toList(growable: false),
          ),
      ],
    );
    for (final state in _states.values) {
      state.items = state.items.map(patch).toList(growable: false);
    }
    for (final section in _announcedHomeItems.keys.toList(growable: false)) {
      _announcedHomeItems[section] = _announcedHomeItems[section]!
          .map(patch)
          .toList(growable: false);
    }
    notifyListeners();
  }

  CatalogItem _markNewBadge(CatalogItem item) {
    return item.copyWith(isNew: _newBadges.isNewItem(item));
  }

  List<CatalogItem> _freshRailItems(CatalogSection section) {
    final items = _itemsForHome(section)
        .map(_markNewBadge)
        .where(_isFreshHomeItem)
        .toList();
    items.sort((a, b) {
      final left = a.addedAt;
      final right = b.addedAt;
      if (left == null && right == null) {
        return 0;
      }
      if (left == null) {
        return 1;
      }
      if (right == null) {
        return -1;
      }
      return right.compareTo(left);
    });
    return items.take(16).toList(growable: false);
  }

  List<HomeRail> _featuredRails() {
    final rails = <HomeRail>[];
    final fresh = <CatalogItem>[
      ..._freshRailItems(CatalogSection.vod),
      ..._freshRailItems(CatalogSection.series),
    ];
    if (fresh.isNotEmpty) {
      rails.add(
        HomeRail(
          id: 'whats-new',
          title: UiText.homeWhatsNew,
          section: fresh.first.section,
          items: fresh.take(16).toList(growable: false),
        ),
      );
    }
    void addSection(CatalogSection section, String id, String title, int limit) {
      final items = _itemsForHome(section)
          .map(_markNewBadge)
          .take(limit)
          .toList(growable: false);
      if (items.isEmpty) {
        return;
      }
      rails.add(
        HomeRail(id: id, title: title, section: section, items: items),
      );
    }

    addSection(CatalogSection.live, 'live-featured', UiText.homeLiveChannels, 16);
    addSection(CatalogSection.vod, 'vod-featured', UiText.catalogVod, 20);
    addSection(CatalogSection.series, 'series-featured', UiText.catalogSeries, 20);
    return rails;
  }

  List<CatalogItem> _pickHeroes() {
    final live = _itemsForHome(CatalogSection.live);
    final vod = _itemsForHome(CatalogSection.vod);
    final series = _itemsForHome(CatalogSection.series);
    final heroes = <CatalogItem>[];
    final seen = <String>{};
    for (final item in [...vod, ...series]) {
      if (!item.hasPoster) {
        continue;
      }
      final key = '${item.section.name}:${item.id}';
      if (!seen.add(key)) {
        continue;
      }
      heroes.add(item);
      if (heroes.length >= 8) {
        break;
      }
    }
    if (heroes.isEmpty) {
      for (final item in live) {
        if (!item.hasPoster) {
          continue;
        }
        heroes.add(item);
        if (heroes.length >= 6) {
          break;
        }
      }
    }
    return heroes;
  }

  /// Carruseles por género: mezcla películas + series (peticiones en paralelo).
  Future<List<HomeRail>> _mixedGenreRails() async {
    final vodCats = _states[CatalogSection.vod]!.categories;
    final seriesCats = _states[CatalogSection.series]!.categories;
    if (vodCats.isEmpty && seriesCats.isEmpty) {
      return const [];
    }
    String norm(String name) =>
        name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final seriesByName = {for (final c in seriesCats) norm(c.name): c};
    final used = <String>{};
    final candidates =
        <
          ({
            String key,
            String title,
            CatalogCategory? vod,
            CatalogCategory? series,
          })
        >[];
    for (final category in [...vodCats, ...seriesCats].take(12)) {
      final key = norm(category.name);
      if (!used.add(key)) {
        continue;
      }
      final vodCat = vodCats.cast<CatalogCategory?>().firstWhere(
        (c) => c != null && norm(c.name) == key,
        orElse: () => null,
      );
      candidates.add((
        key: key,
        title: category.name,
        vod: vodCat,
        series: seriesByName[key],
      ));
      if (candidates.length >= 8) {
        break;
      }
    }

    final fetched = await Future.wait(
      candidates.map((candidate) async {
        final items = <CatalogItem>[];
        try {
          final jobs = <Future<CatalogPage<CatalogItem>>>[];
          if (candidate.vod != null) {
            jobs.add(
              _repository.items(
                CatalogSection.vod,
                query: CatalogQuery(
                  page: 1,
                  limit: 10,
                  categoryId: candidate.vod!.id,
                ),
              ),
            );
          }
          if (candidate.series != null) {
            jobs.add(
              _repository.items(
                CatalogSection.series,
                query: CatalogQuery(
                  page: 1,
                  limit: 10,
                  categoryId: candidate.series!.id,
                ),
              ),
            );
          }
          final pages = await Future.wait(jobs);
          for (final page in pages) {
            items.addAll(page.items);
          }
        } on AppFailure {
          return null;
        }
        if (items.isEmpty) {
          return null;
        }
        items.shuffle();
        return HomeRail(
          id: 'genre-${candidate.key}',
          title: candidate.title,
          section: items.first.section,
          items: items.take(14).toList(growable: false),
        );
      }),
    );
    return fetched.whereType<HomeRail>().toList(growable: false);
  }

  Future<List<HomeRail>> _categoryRails(
    CatalogSection section,
    Iterable<CatalogCategory> categories,
  ) async {
    final list = categories.toList(growable: false);
    final fetched = await Future.wait(
      list.map((category) async {
        try {
          final page = await _repository.items(
            section,
            query: CatalogQuery(page: 1, limit: 14, categoryId: category.id),
          );
          if (page.items.isEmpty) {
            return null;
          }
          return HomeRail(
            id: '${section.name}-${category.id}',
            title: _railTitle(section, category.name),
            section: section,
            items: page.items,
          );
        } on AppFailure {
          return null;
        }
      }),
    );
    return fetched.whereType<HomeRail>().toList(growable: false);
  }

  String _railTitle(CatalogSection section, String category) {
    switch (section) {
      case CatalogSection.live:
        return 'Canales · $category';
      case CatalogSection.vod:
        return 'Películas · $category';
      case CatalogSection.series:
        return 'Series · $category';
    }
  }

  Iterable<String?> _collectImageUrls() sync* {
    for (final item in homeFeed.heroes) {
      yield item.imageUrl;
    }
    for (final rail in homeFeed.rails) {
      for (final item in rail.items) {
        yield item.imageUrl;
      }
    }
    for (final section in CatalogSection.values) {
      for (final item in _states[section]!.items) {
        yield item.imageUrl;
      }
    }
  }

  void reset() {
    tab = BrowseTab.home;
    homePhase = CatalogLoadPhase.idle;
    homeFeed = const HomeFeed();
    homeMessage = null;
    homeNetworkIssue = false;
    warming = false;
    globalSearchQuery = '';
    searchPhase = CatalogLoadPhase.idle;
    searchMovies = const [];
    searchSeries = const [];
    searchChannels = const [];
    searchMessage = null;
    searchNetworkIssue = false;
    _searchInFlight = null;
    _announcedHomeItems.clear();
    for (final value in CatalogSection.values) {
      _states[value] = CatalogSectionState();
    }
    notifyListeners();
  }
}
