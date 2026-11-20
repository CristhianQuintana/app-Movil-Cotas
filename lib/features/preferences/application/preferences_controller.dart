import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/preferences/data/preferences_api.dart';
import 'package:appcotasiptv/features/preferences/data/preferences_store.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:flutter/material.dart';

final class PreferencesController extends ChangeNotifier {
  PreferencesController({
    required PreferencesStore store,
    required PreferencesApi api,
  }) : _store = store,
       _api = api;

  final PreferencesStore _store;
  final PreferencesApi _api;

  UserPreferences preferences = const UserPreferences();
  bool ready = false;
  bool syncing = false;
  String? syncMessage;

  Future<void> load() async {
    preferences = await _store.read();
    UiText.applyLanguage(preferences.language);
    ready = true;
    notifyListeners();
    await syncFromBackend();
  }

  Future<void> syncFromBackend() async {
    try {
      final remote = await _api.fetch();
      if (remote != null) {
        // Conservar idioma/tema locales si el backend aún no los refleja bien.
        preferences = remote.copyWith(
          language: preferences.language,
          themeMode: preferences.themeMode,
          notifications: preferences.notifications,
        );
        await _store.write(preferences);
        notifyListeners();
      }
    } on AppFailure {
      // Sin backend aún: se usan preferencias locales.
    } on Object {
      // Errores inesperados no bloquean la UI.
    }
  }

  Future<void> _persist(UserPreferences next) async {
    preferences = next;
    notifyListeners();
    await _store.write(next);
    syncing = true;
    syncMessage = null;
    notifyListeners();
    try {
      // No reemplazar con la respuesta del API: puede omitir idioma y
      // devolver valores por defecto, deshaciendo el cambio del usuario.
      await _api.save(next);
      await _store.write(next);
    } on AppFailure {
      // Preferencias quedan locales hasta que el backend esté disponible.
    } on Object {
      // Idem.
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _persist(preferences.copyWith(themeMode: mode));

  Future<void> setLanguage(AppLanguage language) async {
    UiText.applyLanguage(language);
    await _persist(preferences.copyWith(language: language));
  }

  Future<void> setNotification(NotificationCategory category, bool enabled) {
    final next = Map<NotificationCategory, bool>.from(preferences.notifications)
      ..[category] = enabled;
    return _persist(preferences.copyWith(notifications: next));
  }

  Future<void> setAutoplayNextEpisode(bool value) =>
      _persist(preferences.copyWith(autoplayNextEpisode: value));

  Future<void> setContinueWatching(bool value) =>
      _persist(preferences.copyWith(continueWatching: value));

  Future<void> setAutoQuality(bool value) =>
      _persist(preferences.copyWith(autoQuality: value));

  Future<void> setConfirmBeforePlay(bool value) =>
      _persist(preferences.copyWith(confirmBeforePlay: value));
}
