import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/notifications/data/inbox_store.dart';
import 'package:appcotasiptv/features/notifications/domain/inbox_notification.dart';
import 'package:appcotasiptv/features/schedule/domain/schedule_models.dart';
import 'package:appcotasiptv/features/session/domain/user_profile.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

final class InboxController extends ChangeNotifier {
  InboxController(this._store);

  final InboxStore _store;

  List<InboxNotification> items = const [];
  List<InboxNotification> _allItems = const [];
  String? _activeUserId;
  bool ready = false;

  int get unreadCount => items.where((item) => !item.read).length;

  Future<void> load({String? userId}) async {
    _activeUserId = userId;
    _allItems = await _store.read();
    // Limpia confirmaciones antiguas ("Recordatorio agendado") sin hora de evento.
    _allItems = _allItems
        .where(
          (item) =>
              item.kind != InboxNotificationKind.reminder ||
              item.eventAt != null ||
              item.id.startsWith('reminder-'),
        )
        .toList(growable: false);
    items = _visibleItems(_allItems);
    ready = true;
    notifyListeners();
  }

  Future<void> refreshFromProfile(UserProfile? profile) async {
    if (profile?.expiresAt == null) {
      return;
    }
    final expires = profile!.expiresAt!.toLocal();
    final days = expires.difference(DateTime.now()).inDays;
    String? title;
    String? body;
    String? id;
    if (days == 1 || (days == 0 && expires.isAfter(DateTime.now()))) {
      id = 'plan-expiry-1d-${expires.toIso8601String().substring(0, 10)}';
      title = UiText.planExpiryBanner1;
      body = 'Renueve su plan para no interrumpir el servicio.';
    } else if (days > 1 && days <= 7) {
      id = 'plan-expiry-7d-${expires.toIso8601String().substring(0, 10)}';
      title = UiText.planExpiryBanner7;
      body =
          'Su plan vence el ${expires.day}/${expires.month}/${expires.year}.';
    }
    if (id == null || title == null || body == null) {
      return;
    }
    if (items.any((item) => item.id == id)) {
      return;
    }
    await add(
      InboxNotification(
        id: id,
        title: title,
        body: body,
        createdAt: DateTime.now().toUtc(),
        kind: InboxNotificationKind.planExpiry,
        eventAt: expires.toUtc(),
        ownerId: profile.id,
      ),
    );
  }

  /// Sincroniza recordatorios agendados como notificaciones con hora de evento.
  Future<void> syncReminders(List<ProgramReminder> reminders) async {
    final scheduled = reminders
        .where((item) => item.state == ReminderState.scheduled)
        .where((item) => item.startAt != null)
        .toList(growable: false);
    final keepIds = <String>{
      for (final item in scheduled) 'reminder-${item.id}',
    };

    var next = items
        .where(
          (item) =>
              item.kind != InboxNotificationKind.reminder ||
              keepIds.contains(item.id) ||
              !item.id.startsWith('reminder-'),
        )
        .toList();

    for (final reminder in scheduled) {
      final id = 'reminder-${reminder.id}';
      final start = reminder.startAt!.toLocal();
      final time = DateFormat('HH:mm').format(start);
      final date = DateFormat('EEE d MMM').format(start);
      final existing = next.where((item) => item.id == id).firstOrNull;
      final notification = InboxNotification(
        id: id,
        title: time,
        body: reminder.programTitle,
        createdAt: existing?.createdAt ?? DateTime.now().toUtc(),
        kind: InboxNotificationKind.reminder,
        read: existing?.read ?? false,
        eventAt: reminder.startAt!.toUtc(),
        channelName: reminder.channelName,
        programTitle: reminder.programTitle,
      );
      // title guarda la hora; body el programa. date queda en channel/meta.
      next = [
        notification.copyWith(
          title: time,
          body: '${reminder.programTitle}\n$date · ${reminder.channelName}',
        ),
        ...next.where((item) => item.id != id),
      ];
    }

    next.sort((a, b) {
      final ae = a.eventAt ?? a.createdAt;
      final be = b.eventAt ?? b.createdAt;
      return be.compareTo(ae);
    });

    items = next;
    await _persistVisibleItems();
    notifyListeners();
  }

  Future<void> add(InboxNotification notification) async {
    await addMany([notification]);
  }

  Future<void> addMany(List<InboxNotification> notifications) async {
    if (notifications.isEmpty) {
      return;
    }
    final next = List<InboxNotification>.of(_allItems);
    for (final notification in notifications) {
      next.removeWhere((item) => _sameIdentity(item, notification));
      next.insert(0, notification);
    }
    _allItems = [...next];
    items = _visibleItems(_allItems);
    await _store.write(_allItems);
    notifyListeners();
  }

  Future<void> markRead(String id) async {
    final selected = items.where((item) => item.id == id).firstOrNull;
    if (selected == null) {
      return;
    }
    _allItems = [
      for (final item in _allItems)
        if (_sameIdentity(item, selected)) item.copyWith(read: true) else item,
    ];
    items = _visibleItems(_allItems);
    await _store.write(_allItems);
    notifyListeners();
  }

  Future<void> markAllRead() async {
    final visible = items.toSet();
    _allItems = [
      for (final item in _allItems)
        if (visible.any((entry) => _sameIdentity(item, entry)))
          item.copyWith(read: true)
        else
          item,
    ];
    items = _visibleItems(_allItems);
    await _store.write(_allItems);
    notifyListeners();
  }

  Future<void> markCatalogUnavailable(String announcementId) async {
    final id = 'catalog-announcement-$announcementId';
    final target = items.where((item) => item.id == id).firstOrNull;
    if (target == null) {
      return;
    }
    _allItems = [
      for (final item in _allItems)
        if (_sameIdentity(item, target))
          item.copyWith(available: false)
        else
          item,
    ];
    items = _visibleItems(_allItems);
    await _store.write(_allItems);
    notifyListeners();
  }

  void clear() {
    items = const [];
    notifyListeners();
  }

  List<InboxNotification> _visibleItems(List<InboxNotification> values) {
    final retained = values.where((item) {
      final owner = item.ownerId;
      return owner == null || _activeUserId == null || owner == _activeUserId;
    });
    return List<InboxNotification>.unmodifiable(retained);
  }

  bool _sameIdentity(InboxNotification left, InboxNotification right) {
    if (left.ownerId != null || right.ownerId != null) {
      return left.ownerId == right.ownerId && left.id == right.id;
    }
    return left.id == right.id;
  }

  Future<void> _persistVisibleItems() async {
    final hidden = _allItems.where(
      (item) =>
          item.ownerId != null &&
          _activeUserId != null &&
          item.ownerId != _activeUserId,
    );
    _allItems = [...items, ...hidden];
    await _store.write(_allItems);
  }
}
