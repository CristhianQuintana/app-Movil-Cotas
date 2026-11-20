import 'dart:async';
import 'dart:math';

import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/notifications/local_notification_service.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:appcotasiptv/features/schedule/data/reminders_store.dart';
import 'package:appcotasiptv/features/schedule/data/schedule_api.dart';
import 'package:appcotasiptv/features/schedule/domain/schedule_models.dart';
import 'package:flutter/foundation.dart';

enum ScheduleSearchPhase { idle, loading, ready, failure }

final class ScheduleController extends ChangeNotifier {
  ScheduleController({
    required ScheduleApi api,
    required RemindersStore store,
    required LocalNotificationService notifications,
    this.onRemindersChanged,
  }) : _api = api,
       _store = store,
       _notifications = notifications;

  final ScheduleApi _api;
  final RemindersStore _store;
  final LocalNotificationService _notifications;

  /// Se invoca tras persistir la lista (p. ej. para sincronizar bandeja).
  final Future<void> Function(List<ProgramReminder> reminders)?
  onRemindersChanged;

  ScheduleSearchPhase searchPhase = ScheduleSearchPhase.idle;
  String searchQuery = '';
  String? searchMessage;
  List<EpgProgramHit> programHits = const [];
  List<ProgramReminder> reminders = const [];
  bool remindersReady = false;

  Object? _searchToken;
  final Map<String, List<EpgProgramHit>> _searchCache = {};
  Timer? _dueWatchdog;

  /// Resultados instantáneos desde caché exacta o por prefijo (mientras llega la API).
  List<EpgProgramHit>? _hitsFromCache(String cacheKey) {
    final exact = _searchCache[cacheKey];
    if (exact != null) {
      return exact;
    }
    // Prefijo más corto ya buscado: filtrar en cliente.
    String? bestShorter;
    for (final key in _searchCache.keys) {
      if (cacheKey.startsWith(key) &&
          (bestShorter == null || key.length > bestShorter.length)) {
        bestShorter = key;
      }
    }
    if (bestShorter != null) {
      final needle = cacheKey;
      return _searchCache[bestShorter]!
          .where((hit) {
            final title = hit.title.toLowerCase();
            final channel = hit.channelName.toLowerCase();
            return title.contains(needle) || channel.contains(needle);
          })
          .toList(growable: false);
    }
    // Consulta más larga en caché: devolver y refinar en red si hace falta.
    for (final entry in _searchCache.entries) {
      if (entry.key.startsWith(cacheKey)) {
        return entry.value
            .where((hit) {
              final title = hit.title.toLowerCase();
              final channel = hit.channelName.toLowerCase();
              return title.contains(cacheKey) || channel.contains(cacheKey);
            })
            .toList(growable: false);
      }
    }
    return null;
  }

  /// Marca loading al instante (antes del debounce) para feedback inmediato.
  void markSearchLoading(String query) {
    final trimmed = query.trim();
    searchQuery = trimmed;
    if (trimmed.length < 2) {
      searchPhase = ScheduleSearchPhase.idle;
      programHits = const [];
      searchMessage = null;
      notifyListeners();
      return;
    }
    final cacheKey = trimmed.toLowerCase();
    final cached = _hitsFromCache(cacheKey);
    if (cached != null) {
      programHits = cached;
      searchPhase = ScheduleSearchPhase.ready;
      searchMessage = cached.isEmpty
          ? 'No encontramos ese programa en la guía disponible'
          : null;
      notifyListeners();
      return;
    }
    searchPhase = ScheduleSearchPhase.loading;
    searchMessage = null;
    notifyListeners();
  }

  Future<void> loadReminders() async {
    final local = await _store.read();
    reminders = _visibleReminders(local);
    remindersReady = true;
    notifyListeners();
    try {
      // Subir pendientes creados offline (id local-…) para que existan en BD.
      await _uploadPendingLocals(local);
      final remote = await _api.listReminders();
      // Con API OK, el backend es la fuente de verdad entre celulares.
      reminders = _visibleReminders(remote);
      await _store.write(reminders);
      for (final reminder in reminders) {
        await _notifications.scheduleReminder(reminder);
      }
      await onRemindersChanged?.call(reminders);
      notifyListeners();
    } on AppFailure {
      // Mantener locales si el backend no responde.
      for (final reminder in reminders) {
        await _notifications.scheduleReminder(reminder);
      }
    } on Object {
      // Ignorar.
    }
    _startDueWatchdog();
    await _notifications.checkDueReminders(reminders);
  }

  /// Revisa cada 20 s si un aviso ya debió dispararse (app abierta / en uso).
  void _startDueWatchdog() {
    _dueWatchdog?.cancel();
    _dueWatchdog = Timer.periodic(const Duration(seconds: 20), (_) {
      unawaited(_notifications.checkDueReminders(reminders));
    });
  }

  @override
  void dispose() {
    _dueWatchdog?.cancel();
    _dueWatchdog = null;
    super.dispose();
  }

  Future<void> _uploadPendingLocals(List<ProgramReminder> local) async {
    for (final item in local) {
      if (!item.id.startsWith('local-')) {
        continue;
      }
      if (item.state != ReminderState.scheduled) {
        continue;
      }
      try {
        await _api.createReminder(
          channelId: item.channelId,
          channelName: item.channelName,
          programTitle: item.programTitle,
          leadTime: item.leadTime,
          epgProgramId: item.epgProgramId,
          startAt: item.startAt,
          endAt: item.endAt,
        );
      } on AppFailure {
        // Se reintentará en el próximo load.
      } on Object {
        // Idem.
      }
    }
  }

  /// Conserva el recordatorio hasta que termine el programa (o 2 h tras el inicio).
  List<ProgramReminder> _visibleReminders(List<ProgramReminder> items) {
    final now = DateTime.now().toUtc();
    return items
        .where((item) {
          if (item.state != ReminderState.scheduled) {
            return false;
          }
          if (item.endAt != null) {
            return !now.isAfter(item.endAt!);
          }
          if (item.startAt != null) {
            return now.isBefore(item.startAt!.add(const Duration(hours: 2)));
          }
          return true;
        })
        .toList(growable: false);
  }

  Future<void> searchPrograms(String query) async {
    final trimmed = query.trim();
    searchQuery = trimmed;
    if (trimmed.isEmpty) {
      searchPhase = ScheduleSearchPhase.idle;
      programHits = const [];
      searchMessage = null;
      notifyListeners();
      return;
    }
    // Backend exige q con mínimo 2 caracteres.
    if (trimmed.length < 2) {
      searchPhase = ScheduleSearchPhase.idle;
      programHits = const [];
      searchMessage = null;
      notifyListeners();
      return;
    }
    final cacheKey = trimmed.toLowerCase();
    final exactCached = _searchCache[cacheKey];
    if (exactCached != null) {
      programHits = exactCached;
      searchPhase = ScheduleSearchPhase.ready;
      searchMessage = exactCached.isEmpty
          ? 'No encontramos ese programa en la guía disponible'
          : null;
      notifyListeners();
      return;
    }
    // Mostrar filtro local de inmediato si hay caché de prefijo; igual pedimos API.
    final prefixHits = _hitsFromCache(cacheKey);
    if (prefixHits != null && prefixHits.isNotEmpty) {
      programHits = prefixHits;
      searchPhase = ScheduleSearchPhase.ready;
      searchMessage = null;
      notifyListeners();
    }
    final token = Object();
    _searchToken = token;
    if (prefixHits == null || prefixHits.isEmpty) {
      if (searchPhase != ScheduleSearchPhase.loading) {
        searchPhase = ScheduleSearchPhase.loading;
        searchMessage = null;
        notifyListeners();
      }
    }
    try {
      final hits = await _api.searchPrograms(trimmed, limit: 12);
      if (!identical(_searchToken, token)) {
        return;
      }
      _searchCache[cacheKey] = hits;
      if (_searchCache.length > 40) {
        _searchCache.remove(_searchCache.keys.first);
      }
      programHits = hits;
      searchPhase = ScheduleSearchPhase.ready;
      searchMessage = hits.isEmpty
          ? 'No encontramos ese programa en la guía disponible'
          : null;
    } on NetworkFailure catch (error) {
      if (!identical(_searchToken, token)) {
        return;
      }
      searchPhase = ScheduleSearchPhase.failure;
      searchMessage = error.userMessage;
      programHits = const [];
    } on AppFailure catch (error) {
      if (!identical(_searchToken, token)) {
        return;
      }
      // Endpoint aún no desplegado: mensaje claro.
      searchPhase = ScheduleSearchPhase.failure;
      searchMessage = error.userMessage;
      programHits = const [];
    } on Object {
      if (!identical(_searchToken, token)) {
        return;
      }
      searchPhase = ScheduleSearchPhase.failure;
      searchMessage = 'No se pudo buscar en la guía.';
      programHits = const [];
    }
    notifyListeners();
  }

  Future<ProgramReminder?> scheduleFromHit(
    EpgProgramHit hit, {
    ReminderLeadTime leadTime = ReminderLeadTime.minutes5,
  }) async {
    final notifyAt = hit.startAt?.subtract(Duration(minutes: leadTime.minutes));
    try {
      final created = await _api.createReminder(
        channelId: hit.channelId,
        channelName: hit.channelName,
        programTitle: hit.title,
        leadTime: leadTime,
        epgProgramId: hit.programId,
        startAt: hit.startAt,
        endAt: hit.endAt,
      );
      return await _upsertLocal(created);
    } on AppFailure {
      final local = ProgramReminder(
        id: 'local-${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(9999)}',
        channelId: hit.channelId,
        channelName: hit.channelName,
        programTitle: hit.title,
        leadTime: leadTime,
        state: ReminderState.scheduled,
        epgProgramId: hit.programId,
        startAt: hit.startAt,
        endAt: hit.endAt,
        notifyAt: notifyAt,
      );
      return _upsertLocal(local);
    }
  }

  Future<ProgramReminder?> scheduleFromChannelProgram({
    required String channelId,
    required String channelName,
    required String programId,
    required String programTitle,
    DateTime? startAt,
    DateTime? endAt,
    ReminderLeadTime leadTime = ReminderLeadTime.minutes5,
  }) {
    return scheduleFromHit(
      EpgProgramHit(
        programId: programId,
        title: programTitle,
        channelId: channelId,
        channelName: channelName,
        startAt: startAt,
        endAt: endAt,
      ),
      leadTime: leadTime,
    );
  }

  Future<void> updateLeadTime(String id, ReminderLeadTime leadTime) async {
    ProgramReminder? updated;
    try {
      updated = await _api.updateReminder(id: id, leadTime: leadTime);
    } on AppFailure {
      final current = reminders.firstWhere(
        (item) => item.id == id,
        orElse: () => throw StateError('missing'),
      );
      final notifyAt = current.startAt?.subtract(
        Duration(minutes: leadTime.minutes),
      );
      updated = current.copyWith(leadTime: leadTime, notifyAt: notifyAt);
    }
    await _upsertLocal(updated);
  }

  Future<void> cancel(String id) async {
    try {
      await _api.cancelReminder(id);
    } on AppFailure {
      // Cancelación local.
    }
    await _notifications.cancelReminder(id);
    reminders = reminders
        .where((item) => item.id != id)
        .toList(growable: false);
    await _store.write(reminders);
    await onRemindersChanged?.call(reminders);
    notifyListeners();
  }

  Future<ProgramReminder> _upsertLocal(ProgramReminder reminder) async {
    final next = [
      reminder,
      ...reminders.where((item) => item.id != reminder.id),
    ];
    reminders = next;
    await _store.write(reminders);
    // Programa alarma exacta del sistema + watchdog en primer plano.
    await _notifications.scheduleReminder(reminder);
    _startDueWatchdog();
    await onRemindersChanged?.call(reminders);
    notifyListeners();
    return reminder;
  }

  void clearSearch() {
    searchQuery = '';
    searchPhase = ScheduleSearchPhase.idle;
    programHits = const [];
    searchMessage = null;
    notifyListeners();
  }
}
