import 'package:appcotasiptv/features/preferences/application/preferences_controller.dart';
import 'package:appcotasiptv/features/progress/application/progress_controller.dart';
import 'package:appcotasiptv/features/schedule/application/schedule_controller.dart';
import 'package:appcotasiptv/features/support/application/support_controller.dart';
import 'package:flutter/material.dart';

class AccountScope extends InheritedWidget {
  const AccountScope({
    super.key,
    required this.preferences,
    required this.progress,
    required this.schedule,
    required this.support,
    required super.child,
  });

  final PreferencesController preferences;
  final ProgressController progress;
  final ScheduleController schedule;
  final SupportController support;

  static AccountScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AccountScope>();
    assert(scope != null, 'AccountScope no encontrado');
    return scope!;
  }

  static AccountScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AccountScope>();
  }

  @override
  bool updateShouldNotify(AccountScope oldWidget) {
    return preferences != oldWidget.preferences ||
        progress != oldWidget.progress ||
        schedule != oldWidget.schedule ||
        support != oldWidget.support;
  }
}
