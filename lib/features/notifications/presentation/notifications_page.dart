import 'dart:async';

import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_repository.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/catalog/presentation/widgets/catalog_poster.dart';
import 'package:appcotasiptv/features/notifications/application/inbox_controller.dart';
import 'package:appcotasiptv/features/notifications/domain/inbox_notification.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({
    super.key,
    required this.inbox,
    required this.catalogRepository,
  });

  final InboxController inbox;
  final CatalogRepository catalogRepository;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final Map<String, Future<ContentDetails?>> _detailsByNotification = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(widget.inbox.markAllRead());
      }
    });
  }

  Future<ContentDetails?>? _detailsFor(InboxNotification item) {
    if (item.kind != InboxNotificationKind.announcement ||
        item.contentId == null) {
      return null;
    }
    final type = item.announcementType?.toUpperCase();
    final (section, id) = switch (type) {
      'MOVIE' || 'VOD' => (CatalogSection.vod, item.contentId!),
      'SERIES' => (CatalogSection.series, item.contentId!),
      'EPISODE' when item.seriesId?.isNotEmpty == true => (
        CatalogSection.series,
        item.seriesId!,
      ),
      _ => (null, null),
    };
    if (section == null || id == null) {
      return null;
    }
    return _detailsByNotification.putIfAbsent(
      item.id,
      () => widget.catalogRepository.details(
        CatalogItem(id: id, name: item.body, section: section),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.inbox,
      builder: (context, _) {
        final items = widget.inbox.items;
        return Scaffold(
          key: const Key('notifications-page'),
          backgroundColor: CotasColors.background,
          appBar: AppBar(
            title: Text(UiText.notificationsTitle),
            actions: [
              if (widget.inbox.unreadCount > 0)
                TextButton(
                  onPressed: widget.inbox.markAllRead,
                  child: Text(UiText.notificationsMarkAll),
                ),
            ],
          ),
          body: items.isEmpty
              ? Center(child: Text(UiText.notificationsEmpty))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _NotificationTile(
                      item: item,
                      detailsFuture: _detailsFor(item),
                      onTap: () => widget.inbox.markRead(item.id),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.detailsFuture,
    required this.onTap,
  });

  final InboxNotification item;
  final Future<ContentDetails?>? detailsFuture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (item.kind == InboxNotificationKind.reminder) {
      return _ReminderNotificationCard(item: item, onTap: onTap);
    }
    if (item.kind == InboxNotificationKind.announcement) {
      return _CatalogAnnouncementCard(
        item: item,
        detailsFuture: detailsFuture,
        onTap: onTap,
      );
    }
    return _GenericNotificationCard(item: item, onTap: onTap);
  }
}

class _CatalogAnnouncementCard extends StatelessWidget {
  const _CatalogAnnouncementCard({
    required this.item,
    required this.detailsFuture,
    required this.onTap,
  });

  final InboxNotification item;
  final Future<ContentDetails?>? detailsFuture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ContentDetails?>(
      future: detailsFuture,
      builder: (context, snapshot) {
        final details = snapshot.data;
        final backdropUrl = item.backdropUrl ?? details?.backdropUrl;
        final posterUrl = item.posterUrl ?? details?.posterUrl;
        final typeLabel = switch (item.announcementType?.toUpperCase()) {
          'MOVIE' || 'VOD' => 'PELÍCULA',
          'SERIES' => 'SERIE',
          'EPISODE' => 'EPISODIO',
          'CHANNEL' || 'LIVE' => 'CANAL',
          _ => 'NOVEDAD',
        };
        final date = (item.publishedAt ?? item.createdAt).toLocal();

        return Material(
          color: item.read ? CotasColors.surfaceHigh : CotasColors.surface,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                if (backdropUrl?.trim().isNotEmpty == true)
                  Positioned.fill(
                    child: CatalogPoster(
                      imageUrl: backdropUrl,
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.76),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 76,
                        height: 108,
                        child: CatalogPoster(
                          imageUrl: posterUrl,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: CotasColors.brandBlueBright.withValues(
                                  alpha: 0.22,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                typeLabel,
                                style: const TextStyle(
                                  color: CotasColors.brandBlueBright,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.body,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: item.read
                                    ? FontWeight.w600
                                    : FontWeight.w800,
                                fontSize: 16,
                                height: 1.2,
                                shadows: const [
                                  Shadow(color: Colors.black, blurRadius: 8),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              DateFormat('dd/MM/yyyy').format(date),
                              style: const TextStyle(
                                color: CotasColors.onSurfaceVariant,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!item.read) ...[
                        const SizedBox(width: 10),
                        const Icon(
                          Icons.circle,
                          color: CotasColors.secondary,
                          size: 10,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReminderNotificationCard extends StatelessWidget {
  const _ReminderNotificationCard({required this.item, required this.onTap});

  final InboxNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final event = item.eventAt?.toLocal();
    final now = DateTime.now();
    final timeLabel = event == null
        ? '--:--'
        : DateFormat('HH:mm').format(event);
    final dateLabel = event == null
        ? ''
        : DateFormat('EEE d MMM').format(event);
    final remaining = event == null
        ? null
        : _remainingLabel(event.difference(now));
    final program = item.programTitle?.trim().isNotEmpty == true
        ? item.programTitle!
        : item.body.split('\n').first;
    final channel = item.channelName?.trim() ?? '';

    return Material(
      color: item.read
          ? CotasColors.surfaceHigh
          : CotasColors.brandBlue.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 76,
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 6,
                ),
                decoration: BoxDecoration(
                  color: CotasColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: CotasColors.brandBlueBright.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      timeLabel,
                      style: const TextStyle(
                        color: CotasColors.brandBlueBright,
                        fontWeight: FontWeight.w900,
                        fontSize: 22,
                        height: 1.05,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateLabel,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CotasColors.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (remaining != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: CotasColors.secondary.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          remaining,
                          style: const TextStyle(
                            color: CotasColors.secondary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    Text(
                      program,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: item.read
                            ? FontWeight.w700
                            : FontWeight.w800,
                        fontSize: 15.5,
                        height: 1.25,
                      ),
                    ),
                    if (channel.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        channel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: CotasColors.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!item.read)
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 4, left: 8),
                  decoration: const BoxDecoration(
                    color: CotasColors.secondary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _remainingLabel(Duration delta) {
    if (delta.isNegative) {
      final late = delta.abs();
      if (late.inMinutes < 60) {
        return UiText.notificationStartedAgo(late.inMinutes);
      }
      return UiText.notificationAlreadyStarted;
    }
    if (delta.inMinutes < 1) {
      return UiText.notificationStartingNow;
    }
    if (delta.inMinutes < 60) {
      return UiText.notificationInMinutes(delta.inMinutes);
    }
    if (delta.inHours < 24) {
      final hours = delta.inHours;
      final mins = delta.inMinutes.remainder(60);
      return mins == 0
          ? UiText.notificationInHours(hours)
          : UiText.notificationInHoursMinutes(hours, mins);
    }
    final days = delta.inDays;
    return UiText.notificationInDays(days);
  }
}

class _GenericNotificationCard extends StatelessWidget {
  const _GenericNotificationCard({required this.item, required this.onTap});

  final InboxNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final when = item.eventAt?.toLocal() ?? item.createdAt.toLocal();
    final timeLabel = DateFormat('HH:mm').format(when);
    final dateLabel = DateFormat('dd/MM/yyyy').format(when);

    return Material(
      color: item.read
          ? CotasColors.surfaceHigh.withValues(alpha: 0.7)
          : CotasColors.brandBlue.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                _iconFor(item.kind),
                color: item.read
                    ? CotasColors.onSurfaceVariant
                    : CotasColors.brandBlueBright,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontWeight: item.read
                            ? FontWeight.w600
                            : FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(item.body, style: const TextStyle(height: 1.35)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          timeLabel,
                          style: const TextStyle(
                            color: CotasColors.brandBlueBright,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          dateLabel,
                          style: const TextStyle(
                            color: CotasColors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!item.read)
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 4, left: 8),
                  decoration: const BoxDecoration(
                    color: CotasColors.secondary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(InboxNotificationKind kind) {
    return switch (kind) {
      InboxNotificationKind.planExpiry => Icons.event_busy_outlined,
      InboxNotificationKind.reminder => Icons.alarm_outlined,
      InboxNotificationKind.announcement => Icons.campaign_outlined,
      InboxNotificationKind.update => Icons.system_update_outlined,
      InboxNotificationKind.other => Icons.notifications_outlined,
    };
  }
}
