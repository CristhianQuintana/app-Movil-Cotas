import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/app/widgets/success_check_bubble.dart';
import 'package:appcotasiptv/features/preferences/domain/user_preferences.dart';
import 'package:flutter/material.dart';

/// Etiqueta larga de antelación ("5 minutos antes").
String reminderLeadLabel(ReminderLeadTime lead) {
  final en = UiText.language == AppLanguage.en;
  return switch (lead) {
    ReminderLeadTime.minutes5 => en ? '5 minutes before' : '5 minutos antes',
    ReminderLeadTime.minutes10 => en ? '10 minutes before' : '10 minutos antes',
    ReminderLeadTime.minutes15 => en ? '15 minutes before' : '15 minutos antes',
    ReminderLeadTime.minutes30 => en ? '30 minutes before' : '30 minutos antes',
    ReminderLeadTime.hour1 => en ? '1 hour before' : '1 hora antes',
  };
}

/// Etiqueta corta ("5 min").
String reminderLeadShortLabel(ReminderLeadTime lead) {
  return switch (lead) {
    ReminderLeadTime.minutes5 => '5 min',
    ReminderLeadTime.minutes10 => '10 min',
    ReminderLeadTime.minutes15 => '15 min',
    ReminderLeadTime.minutes30 => '30 min',
    ReminderLeadTime.hour1 => '1 h',
  };
}

/// Diálogo para elegir la antelación del aviso. Devuelve `null` si se cancela.
Future<ReminderLeadTime?> showReminderLeadDialog(
  BuildContext context, {
  ReminderLeadTime initial = ReminderLeadTime.minutes5,
  String? title,
  String? confirmLabel,
}) {
  var lead = initial;
  return showDialog<ReminderLeadTime>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: CotasColors.surfaceHigh,
            title: Text(title ?? UiText.scheduleReminder),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  UiText.reminderPickLead,
                  style: const TextStyle(
                    color: CotasColors.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<ReminderLeadTime>(
                  key: const Key('reminder-lead-dropdown'),
                  initialValue: lead,
                  dropdownColor: CotasColors.surfaceHigh,
                  decoration: InputDecoration(labelText: UiText.reminderLead),
                  items: ReminderLeadTime.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(reminderLeadLabel(value)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => lead = value);
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(UiText.cancel),
              ),
              FilledButton(
                key: const Key('reminder-lead-confirm'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                ),
                onPressed: () => Navigator.pop(dialogContext, lead),
                child: Text(confirmLabel ?? UiText.reminderConfirm),
              ),
            ],
          );
        },
      );
    },
  );
}

/// Confirmación visual breve (burbuja naranja + check).
void showReminderScheduledHint(BuildContext context) {
  showSuccessCheckBubble(context);
}
