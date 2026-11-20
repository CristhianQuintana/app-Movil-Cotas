import 'dart:convert';
import 'dart:io';

import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/notifications/application/catalog_announcement_sync.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/schedule/domain/schedule_models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Notificaciones locales (recordatorios). Los vencimientos de plan los envía el backend.
final class LocalNotificationService
    implements CatalogAnnouncementNotifications {
  LocalNotificationService();

  /// Canal nuevo (v5) para aplicar tono personalizado; Android no actualiza canales viejos.
  static const _channelId = 'cotas_reminders_v5';
  static const _catalogChannelId = 'cotas_catalog_v1';
  static const _firedPrefsKey = 'cotas.reminders.fired.ids';
  static const _androidSound = RawResourceAndroidNotificationSound(
    'cotas_reminder',
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool? _exactAlarmsAllowed;
  final Set<String> _firedIds = {};
  void Function(String? payload)? _catalogTapCallback;
  bool _launchPayloadChecked = false;

  bool get isReady => _ready;
  bool? get exactAlarmsAllowed => _exactAlarmsAllowed;

  @override
  Future<bool> canShowCatalogNotifications() async {
    if (!_ready) {
      return false;
    }
    if (!kIsWeb && Platform.isAndroid) {
      final enabled = await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.areNotificationsEnabled();
      return enabled ?? true;
    }
    return true;
  }

  Future<bool> requestCatalogPermission() async {
    if (!_ready) {
      await init();
    }
    if (!kIsWeb && Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission();
      final enabled = granted ?? await canShowCatalogNotifications();
      if (!enabled) {
        await android?.openAppNotificationSettings();
      }
      return enabled;
    }
    if (!kIsWeb && Platform.isIOS) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return granted ?? true;
    }
    return true;
  }

  Future<void> consumeLaunchPayload() async {
    if (!_ready || _launchPayloadChecked) {
      return;
    }
    _launchPayloadChecked = true;
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp == true) {
      _catalogTapCallback?.call(details?.notificationResponse?.payload);
    }
  }

  @override
  Future<void> showCatalogNotification({
    required CatalogAnnouncement announcement,
    required String title,
    required String body,
  }) async {
    if (!_ready) {
      throw StateError('El servicio de notificaciones no está inicializado.');
    }
    final type = announcement.announcementType;
    if (type == null) {
      throw const FormatException('Tipo de anuncio no válido.');
    }
    final payload = jsonEncode({
      'announcementId': announcement.id,
      'type': type.name.toUpperCase(),
      'contentId': announcement.contentId,
      'title': announcement.title,
      'seriesId': announcement.seriesId,
      'seasonNumber': announcement.seasonNumber,
      'episodeNumber': announcement.episodeNumber,
    });
    await _plugin.show(
      id: _stableNotificationId(announcement.id),
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _catalogChannelId,
          'Novedades del catálogo',
          channelDescription: 'Avisos de películas, series y episodios nuevos',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          category: AndroidNotificationCategory.recommendation,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: payload,
    );
  }

  @override
  Future<void> showCatalogSummary({
    required String type,
    required int count,
    required String syncCursor,
  }) async {
    if (!_ready) {
      throw StateError('El servicio de notificaciones no está inicializado.');
    }
    await _plugin.show(
      id: _stableNotificationId('summary:$type:$syncCursor'),
      title: UiText.catalogNotificationSummaryTitle,
      body: UiText.catalogNotificationSummary(type, count),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _catalogChannelId,
          'Novedades del catálogo',
          channelDescription: 'Avisos de películas, series y episodios nuevos',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          category: AndroidNotificationCategory.recommendation,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode({'screen': 'notifications'}),
    );
  }

  int _stableNotificationId(String value) {
    var hash = 0x811c9dc5;
    for (final unit in utf8.encode(value)) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    final id = hash & 0x7fffffff;
    return id == 0 ? 1 : id;
  }

  Future<void> init({void Function(String? payload)? onCatalogTap}) async {
    _catalogTapCallback = onCatalogTap ?? _catalogTapCallback;
    if (_ready) {
      return;
    }
    try {
      tz_data.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('America/Lima'));
      } on Object {
        // Si falta la zona, se usa la del dispositivo.
      }
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(android: android, iOS: ios),
        onDidReceiveNotificationResponse: (response) {
          _catalogTapCallback?.call(response.payload);
        },
      );

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();
      // Android 12+: sin alarma exacta el aviso llega tarde o nunca.
      await androidPlugin?.requestExactAlarmsPermission();
      _exactAlarmsAllowed = await androidPlugin
          ?.canScheduleExactNotifications();
      debugPrint('cotas notifications exactAlarmsAllowed=$_exactAlarmsAllowed');

      await androidPlugin?.createNotificationChannel(
        AndroidNotificationChannel(
          _channelId,
          'Recordatorios de programas',
          description: 'Avisos cuando un programa está por empezar',
          importance: Importance.max,
          playSound: true,
          sound: _androidSound,
          enableVibration: true,
          showBadge: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _catalogChannelId,
          'Novedades del catálogo',
          description: 'Avisos de películas, series y episodios nuevos',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          'cotas_session_v1',
          'Sesiones de dispositivos',
          description:
              'Avisos cuando se cierra sesión en un televisor u otro aparato',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );

      try {
        final prefs = await SharedPreferences.getInstance();
        _firedIds.addAll(prefs.getStringList(_firedPrefsKey) ?? const []);
      } on Object {
        // Sin prefs (tests / plugin): se sigue sin persistir disparos.
      }

      _ready = true;
    } on Object catch (error, stack) {
      debugPrint('cotas notifications init failed: $error\n$stack');
      _ready = false;
    }
  }

  Future<void> scheduleReminder(ProgramReminder reminder) async {
    if (!_ready || reminder.state != ReminderState.scheduled) {
      return;
    }
    final start = reminder.startAt;
    if (start == null) {
      return;
    }

    final fireLocal = _fireLocal(reminder);
    if (fireLocal == null) {
      return;
    }
    // Si ya pasó la hora del aviso, no reprogramar (el watchdog cubre el hueco).
    if (fireLocal.isBefore(DateTime.now())) {
      return;
    }

    final id = _notificationId(reminder.id);
    final startLocal = start.toLocal();
    final time = DateFormat('HH:mm').format(startLocal);
    final title = '$time · ${reminder.programTitle}';
    final body =
        'En ${reminder.channelName} · empieza en ${reminder.leadTime.minutes} min';
    final details = _details();
    final scheduledDate = tz.TZDateTime(
      tz.local,
      fireLocal.year,
      fireLocal.month,
      fireLocal.day,
      fireLocal.hour,
      fireLocal.minute,
      fireLocal.second,
    );

    try {
      await _plugin.cancel(id: id);
    } on Object {
      // Ignorar.
    }

    var scheduled = false;
    if (!kIsWeb && Platform.isAndroid) {
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
        scheduled = true;
      } on Object catch (error) {
        debugPrint('cotas exact alarm failed, trying alarmClock: $error');
        try {
          await _plugin.zonedSchedule(
            id: id,
            title: title,
            body: body,
            scheduledDate: scheduledDate,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.alarmClock,
          );
          scheduled = true;
        } on Object catch (error2) {
          debugPrint('cotas alarmClock failed: $error2');
        }
      }
    }
    if (!scheduled) {
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
        scheduled = true;
      } on Object catch (error) {
        debugPrint('cotas schedule reminder failed: $error');
      }
    }
    if (scheduled) {
      debugPrint(
        'cotas reminder scheduled id=${reminder.id} at=$scheduledDate',
      );
    }
  }

  /// Comprueba recordatorios vencidos (app en primer plano / al volver).
  /// Cubre fallos de AlarmManager y permisos denegados.
  Future<void> checkDueReminders(List<ProgramReminder> reminders) async {
    if (!_ready) {
      return;
    }
    final now = DateTime.now();
    for (final reminder in reminders) {
      if (reminder.state != ReminderState.scheduled ||
          reminder.startAt == null) {
        continue;
      }
      if (_firedIds.contains(reminder.id)) {
        continue;
      }
      final fireLocal = _fireLocal(reminder);
      if (fireLocal == null) {
        continue;
      }
      // Ventana: desde la hora del aviso hasta 2 min después del inicio.
      final startLocal = reminder.startAt!.toLocal();
      final windowEnd = startLocal.add(const Duration(minutes: 2));
      if (now.isBefore(fireLocal)) {
        continue;
      }
      if (now.isAfter(windowEnd)) {
        continue;
      }
      await _showNow(reminder);
    }
  }

  Future<void> cancelReminder(String reminderId) async {
    if (!_ready) {
      return;
    }
    await _plugin.cancel(id: _notificationId(reminderId));
  }

  /// Disparo inmediato con tono (útil para verificar permisos / sonido).
  Future<void> showReminderTest() async {
    if (!_ready) {
      return;
    }
    await _plugin.show(
      id: 900010,
      title: 'COTAS · Recordatorio',
      body: 'Prueba de aviso con tono.',
      notificationDetails: _details(),
    );
  }

  Future<void> showPlanExpiryPreview({
    required String title,
    required String body,
  }) async {
    if (!_ready) {
      return;
    }
    await _plugin.show(
      id: 900001,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'cotas_plan',
          'Vencimiento del plan',
          channelDescription: 'Avisos de vencimiento de suscripción',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  /// Aviso inmediato de sesión (p. ej. cierre remoto en TV u otro aparato).
  Future<void> showSessionAlert({
    required String title,
    required String body,
    String? dedupeKey,
  }) async {
    if (!_ready) {
      return;
    }
    final id = dedupeKey == null
        ? 900100
        : 900100 + (dedupeKey.hashCode & 0xffff);
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'cotas_session_v1',
            'Sesiones de dispositivos',
            channelDescription:
                'Avisos cuando se cierra sesión en un televisor u otro aparato',
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            category: AndroidNotificationCategory.status,
            visibility: NotificationVisibility.public,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
    } on Object catch (error) {
      debugPrint('cotas session alert failed: $error');
    }
  }

  Future<void> _showNow(ProgramReminder reminder) async {
    final start = reminder.startAt;
    if (start == null) {
      return;
    }
    final time = DateFormat('HH:mm').format(start.toLocal());
    final id = _notificationId(reminder.id);
    try {
      await _plugin.cancel(id: id);
      await _plugin.show(
        id: id,
        title: '$time · ${reminder.programTitle}',
        body:
            'En ${reminder.channelName} · empieza en ${reminder.leadTime.minutes} min',
        notificationDetails: _details(),
      );
      _firedIds.add(reminder.id);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_firedPrefsKey, _firedIds.toList());
    } on Object catch (error) {
      debugPrint('cotas show reminder failed: $error');
    }
  }

  DateTime? _fireLocal(ProgramReminder reminder) {
    final start = reminder.startAt;
    if (start == null) {
      return null;
    }
    return start.toLocal().subtract(
      Duration(minutes: reminder.leadTime.minutes),
    );
  }

  int _notificationId(String reminderId) => reminderId.hashCode & 0x7fffffff;

  NotificationDetails _details() {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'Recordatorios de programas',
        channelDescription: 'Avisos cuando un programa está por empezar',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        sound: _androidSound,
        enableVibration: true,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        fullScreenIntent: false,
        ticker: 'Programa por empezar',
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      ),
    );
  }
}
