import 'package:flutter/material.dart';

enum AppLanguage { es, en }

enum NotificationCategory {
  newMovies,
  newSeries,
  newEpisodes,
  appUpdates,
  planExpiry,
  programReminders,
  announcements,
}

enum ReminderLeadTime {
  minutes5(5),
  minutes10(10),
  minutes15(15),
  minutes30(30),
  hour1(60);

  const ReminderLeadTime(this.minutes);
  final int minutes;

  static ReminderLeadTime fromMinutes(int value) {
    for (final option in ReminderLeadTime.values) {
      if (option.minutes == value) {
        return option;
      }
    }
    return ReminderLeadTime.minutes5;
  }
}

enum WatchStatus { notStarted, inProgress, completed }

/// Preferencias de la cuenta (local + sync backend).
final class UserPreferences {
  const UserPreferences({
    this.themeMode = ThemeMode.system,
    this.language = AppLanguage.es,
    this.notifications = const {
      NotificationCategory.newMovies: true,
      NotificationCategory.newSeries: true,
      NotificationCategory.newEpisodes: true,
      NotificationCategory.appUpdates: true,
      NotificationCategory.planExpiry: true,
      NotificationCategory.programReminders: true,
      NotificationCategory.announcements: true,
    },
    this.autoplayNextEpisode = true,
    this.continueWatching = true,
    this.autoQuality = true,
    this.confirmBeforePlay = false,
  });

  final ThemeMode themeMode;
  final AppLanguage language;
  final Map<NotificationCategory, bool> notifications;
  final bool autoplayNextEpisode;
  final bool continueWatching;
  final bool autoQuality;
  final bool confirmBeforePlay;

  Locale get locale => switch (language) {
    AppLanguage.es => const Locale('es'),
    AppLanguage.en => const Locale('en'),
  };

  bool isNotificationEnabled(NotificationCategory category) =>
      notifications[category] ?? true;

  UserPreferences copyWith({
    ThemeMode? themeMode,
    AppLanguage? language,
    Map<NotificationCategory, bool>? notifications,
    bool? autoplayNextEpisode,
    bool? continueWatching,
    bool? autoQuality,
    bool? confirmBeforePlay,
  }) {
    return UserPreferences(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      notifications: notifications ?? this.notifications,
      autoplayNextEpisode: autoplayNextEpisode ?? this.autoplayNextEpisode,
      continueWatching: continueWatching ?? this.continueWatching,
      autoQuality: autoQuality ?? this.autoQuality,
      confirmBeforePlay: confirmBeforePlay ?? this.confirmBeforePlay,
    );
  }

  Map<String, Object?> toJson() => {
    'themeMode': themeMode.name,
    'language': language.name,
    'notifications': {
      for (final entry in notifications.entries) entry.key.name: entry.value,
    },
    'autoplayNextEpisode': autoplayNextEpisode,
    'continueWatching': continueWatching,
    'autoQuality': autoQuality,
    'confirmBeforePlay': confirmBeforePlay,
  };

  static UserPreferences fromJson(Map<String, Object?> json) {
    final themeRaw = json['themeMode'];
    final langRaw = json['language'];
    final notifRaw = json['notifications'];
    ThemeMode theme = ThemeMode.system;
    if (themeRaw is String) {
      theme = ThemeMode.values.firstWhere(
        (value) => value.name == themeRaw,
        orElse: () => ThemeMode.system,
      );
    }
    AppLanguage language = AppLanguage.es;
    if (langRaw is String) {
      language = AppLanguage.values.firstWhere(
        (value) => value.name == langRaw,
        orElse: () => AppLanguage.es,
      );
    }
    final notifications = <NotificationCategory, bool>{
      for (final category in NotificationCategory.values) category: true,
    };
    if (notifRaw is Map) {
      for (final category in NotificationCategory.values) {
        final value = notifRaw[category.name];
        if (value is bool) {
          notifications[category] = value;
        }
      }
    }
    return UserPreferences(
      themeMode: theme,
      language: language,
      notifications: notifications,
      autoplayNextEpisode: json['autoplayNextEpisode'] as bool? ?? true,
      continueWatching: json['continueWatching'] as bool? ?? true,
      autoQuality: json['autoQuality'] as bool? ?? true,
      confirmBeforePlay: json['confirmBeforePlay'] as bool? ?? false,
    );
  }
}
