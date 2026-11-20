import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/notifications/application/inbox_controller.dart';
import 'package:appcotasiptv/features/notifications/data/catalog_announcement_store.dart';
import 'package:appcotasiptv/features/notifications/domain/inbox_notification.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:flutter/foundation.dart';

typedef AnnouncementPageFetcher = Future<CatalogAnnouncementPage> Function({
  String? since,
  String? cursor,
});

abstract interface class CatalogAnnouncementNotifications {
  Future<bool> canShowCatalogNotifications();

  Future<void> showCatalogNotification({
    required CatalogAnnouncement announcement,
    required String title,
    required String body,
  });

  Future<void> showCatalogSummary({
    required String type,
    required int count,
    required String syncCursor,
  });
}

final class CatalogAnnouncementSync {
  CatalogAnnouncementSync({
    required AnnouncementPageFetcher fetchPage,
    required CatalogAnnouncementStore store,
    required InboxController inbox,
    required CatalogAnnouncementNotifications notifications,
    required UserPreferences Function() readPreferences,
  }) : _fetchPage = fetchPage,
       _store = store,
       _inbox = inbox,
       _notifications = notifications,
       _readPreferences = readPreferences;

  static const maxPagesPerSync = 10000;
  static const individualNotificationLimit = 5;

  final AnnouncementPageFetcher _fetchPage;
  final CatalogAnnouncementStore _store;
  final InboxController _inbox;
  final CatalogAnnouncementNotifications _notifications;
  final UserPreferences Function() _readPreferences;

  Future<void>? _inFlight;

  Future<void> sync({required String userId}) async {
    final existing = _inFlight;
    if (existing != null) {
      await existing;
      return;
    }
    final task = _run(userId);
    _inFlight = task;
    try {
      await task;
    } finally {
      if (identical(_inFlight, task)) {
        _inFlight = null;
      }
    }
  }

  Future<void> _run(String userId) async {
    if (userId.trim().isEmpty || !await _store.canSync(userId)) {
      return;
    }
    await _store.recordAttempt(userId);
    try {
      await _synchronize(userId);
      await _store.recordSuccess(userId);
    } on Object catch (error, stack) {
      await _store.recordFailure(
        userId,
        retryAfter: error is ApiFailure && error.statusCode == 429
            ? error.retryAfter
            : null,
      );
      debugPrint('cotas catalog announcement sync failed: $error\n$stack');
      rethrow;
    }
  }

  Future<void> _synchronize(String userId) async {
    final since = await _store.readSyncCursor(userId);
    final firstSync = since == null;
    final processed = await _store.readProcessedIds(userId);
    final pendingNotifications = <CatalogAnnouncement>[];
    final pendingIds = <String>[];
    final pageCursors = <String>{};
    String? pageCursor;
    String? highWatermark;

    for (var pageNumber = 0; pageNumber < maxPagesPerSync; pageNumber++) {
      final page = await _fetchPage(since: since, cursor: pageCursor);
      final pageWatermark = page.syncCursor;
      if (pageWatermark != null && pageWatermark.isNotEmpty) {
        if (highWatermark != null && highWatermark != pageWatermark) {
          throw const FormatException(
            'El cursor de sincronización cambió durante la paginación.',
          );
        }
        highWatermark = pageWatermark;
      }

      final additions = <InboxNotification>[];
      final newlyProcessed = <String>[];
      for (final announcement in page.items) {
        if (announcement.id.isEmpty) {
          throw const FormatException('El anuncio no tiene un UUID válido.');
        }
        final type = announcement.announcementType;
        if (type == null) {
          throw const FormatException('El anuncio tiene un tipo no válido.');
        }
        if (processed.contains(announcement.id)) {
          continue;
        }
        if (!announcement.available) {
          newlyProcessed.add(announcement.id);
          continue;
        }

        final name = announcement.title?.trim();
        final fallback = _fallbackLabel(type);
        final contentName = name == null || name.isEmpty ? fallback : name;
        final kindLabel = _notificationTitle(type);
        additions.add(
          InboxNotification(
            id: 'catalog-announcement-${announcement.id}',
            title: kindLabel,
            body: contentName,
            createdAt: announcement.detectedAt ?? announcement.createdAt,
            kind: InboxNotificationKind.announcement,
            read: firstSync,
            ownerId: userId,
            announcementType: type.name.toUpperCase(),
            contentId: announcement.contentId,
            posterUrl: announcement.posterUrl,
            backdropUrl: announcement.backdropUrl,
            publishedAt: announcement.publishedAt,
            seriesId: announcement.seriesId,
            seasonNumber: announcement.seasonNumber,
            episodeNumber: announcement.episodeNumber,
          ),
        );
        newlyProcessed.add(announcement.id);
        if (!firstSync &&
            _preferenceEnabled(type, _readPreferences()) &&
            !_containsAnnouncement(pendingNotifications, announcement.id)) {
          pendingNotifications.add(announcement);
          pendingIds.add(announcement.id);
        }
      }

      await _inbox.addMany(additions);
      final silentIds = newlyProcessed
          .where((id) => !pendingIds.contains(id))
          .toList(growable: false);
      if (silentIds.isNotEmpty) {
        await _store.markProcessed(userId, silentIds);
        processed.addAll(silentIds);
      }
      if (page.hasMore) {
        final next = page.nextCursor;
        if (next == null || next.isEmpty || !pageCursors.add(next)) {
          throw const FormatException('El cursor de página no es válido.');
        }
        pageCursor = next;
        continue;
      }
      if (page.nextCursor != null) {
        throw const FormatException(
          'La última página debe tener nextCursor nulo.',
        );
      }
      if (highWatermark == null) {
        throw const FormatException(
          'La respuesta no contiene syncCursor para confirmar el lote.',
        );
      }

      if (!firstSync && pendingNotifications.isNotEmpty) {
        final canNotify = await _notifications.canShowCatalogNotifications();
        if (canNotify) {
          await _presentPending(
            announcements: pendingNotifications,
            cursor: highWatermark,
          );
          await _store.markProcessed(userId, pendingIds);
        } else {
          await _store.markProcessed(userId, pendingIds);
        }
        processed.addAll(pendingIds);
      }
      await _store.commitSyncCursor(userId, highWatermark);
      return;
    }
    throw StateError(
      'La sincronización superó el máximo de páginas permitido.',
    );
  }

  bool _preferenceEnabled(
    CatalogAnnouncementType type,
    UserPreferences preferences,
  ) {
    final category = switch (type) {
      CatalogAnnouncementType.movie => NotificationCategory.newMovies,
      CatalogAnnouncementType.series => NotificationCategory.newSeries,
      CatalogAnnouncementType.episode => NotificationCategory.newEpisodes,
    };
    return preferences.isNotificationEnabled(category);
  }

  String _notificationTitle(CatalogAnnouncementType type) => switch (type) {
    CatalogAnnouncementType.movie => UiText.catalogNewMovieTitle,
    CatalogAnnouncementType.series => UiText.catalogNewSeriesTitle,
    CatalogAnnouncementType.episode => UiText.catalogNewEpisodeTitle,
  };

  String _fallbackLabel(CatalogAnnouncementType type) => switch (type) {
    CatalogAnnouncementType.movie => UiText.catalogNewMovieFallback,
    CatalogAnnouncementType.series => UiText.catalogNewSeriesFallback,
    CatalogAnnouncementType.episode => UiText.catalogNewEpisodeFallback,
  };

  bool _containsAnnouncement(
    List<CatalogAnnouncement> values,
    String announcementId,
  ) => values.any((item) => item.id == announcementId);

  Future<void> _presentPending({
    required List<CatalogAnnouncement> announcements,
    required String cursor,
  }) async {
    if (announcements.length <= individualNotificationLimit) {
      for (final announcement in announcements) {
        final type = announcement.announcementType!;
        final label = _notificationTitle(type);
        final name = announcement.title?.trim();
        final fallback = _fallbackLabel(type);
        await _notifications.showCatalogNotification(
          announcement: announcement,
          title: label,
          body: name == null || name.isEmpty ? fallback : name,
        );
      }
      return;
    }

    final byType = <String, int>{};
    for (final announcement in announcements) {
      final type = announcement.announcementType!.name.toUpperCase();
      byType.update(type, (count) => count + 1, ifAbsent: () => 1);
    }
    for (final entry in byType.entries) {
      await _notifications.showCatalogSummary(
        type: entry.key,
        count: entry.value,
        syncCursor: cursor,
      );
    }
  }
}
