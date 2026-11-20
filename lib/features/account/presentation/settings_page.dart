import 'dart:async';

import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/performance/performance_manager.dart';
import 'package:appcotasiptv/core/performance/performance_profile.dart';
import 'package:appcotasiptv/features/account/presentation/terms_page.dart';
import 'package:appcotasiptv/features/preferences/application/preferences_controller.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:flutter/material.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.preferences,
    required this.performance,
    this.onRequestNotificationPermission,
  });

  final PreferencesController preferences;
  final PerformanceManager performance;
  final Future<bool> Function()? onRequestNotificationPermission;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([preferences, performance]),
      builder: (context, _) {
        final prefs = preferences.preferences;
        return Theme(
          data: CotasTheme.dark(),
          child: Scaffold(
          key: const Key('settings-page'),
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(UiText.accountSettings),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _SectionTitle(UiText.settingsLanguage),
              SegmentedButton<AppLanguage>(
                segments: [
                  ButtonSegment(
                    value: AppLanguage.es,
                    label: Text(UiText.settingsLanguageEs),
                  ),
                  ButtonSegment(
                    value: AppLanguage.en,
                    label: Text(UiText.settingsLanguageEn),
                  ),
                ],
                selected: {prefs.language},
                onSelectionChanged: (value) async {
                  final language = value.first;
                  await preferences.setLanguage(language);
                  if (!context.mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(UiText.settingsLanguageApplied)),
                  );
                },
              ),
              const SizedBox(height: 24),
              _SectionTitle(UiText.settingsPerformance),
              Text(
                _performanceNow(performance.effective),
                key: const Key('settings-performance-active'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              RadioGroup<PerformanceMode>(
                groupValue: performance.mode,
                onChanged: (value) {
                  if (value != null) {
                    unawaited(performance.setMode(value));
                  }
                },
                child: Column(
                  children: [
                    RadioListTile<PerformanceMode>(
                      key: const Key('settings-performance-automatic'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(UiText.settingsPerformanceAuto),
                      value: PerformanceMode.automatic,
                    ),
                    RadioListTile<PerformanceMode>(
                      key: const Key('settings-performance-visual'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(UiText.settingsPerformanceVisual),
                      value: PerformanceMode.visualHigh,
                    ),
                    RadioListTile<PerformanceMode>(
                      key: const Key('settings-performance-balanced'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(UiText.settingsPerformanceBalanced),
                      value: PerformanceMode.balanced,
                    ),
                    RadioListTile<PerformanceMode>(
                      key: const Key('settings-performance-max'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(UiText.settingsPerformanceMax),
                      value: PerformanceMode.maxPerformance,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SectionTitle(UiText.settingsNotifications),
              ListTile(
                key: const Key('settings-notification-permission'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.notifications_active_outlined),
                title: Text(UiText.notificationPermissionSettings),
                onTap: onRequestNotificationPermission == null
                    ? null
                    : () async {
                        final granted = await onRequestNotificationPermission!();
                        if (!context.mounted) {
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              granted
                                  ? UiText.notificationPermissionGranted
                                  : UiText.notificationPermissionDenied,
                            ),
                          ),
                        );
                      },
              ),
              const SizedBox(height: 12),
              _SectionTitle(UiText.settingsTerms),
              ListTile(
                key: const Key('settings-terms'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.gavel_outlined),
                title: Text(UiText.settingsTerms),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const TermsPage()),
                  );
                },
              ),
            ],
          ),
          ),
        );
      },
    );
  }

  String _performanceNow(PerformanceProfile profile) {
    return switch (profile) {
      PerformanceProfile.high => UiText.settingsPerformanceNowFull,
      PerformanceProfile.balanced => UiText.settingsPerformanceNowBalanced,
      PerformanceProfile.low => UiText.settingsPerformanceNowLight,
    };
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}
