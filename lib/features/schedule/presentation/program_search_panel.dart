import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/schedule/application/schedule_controller.dart';
import 'package:appcotasiptv/features/schedule/domain/schedule_models.dart';
import 'package:appcotasiptv/features/schedule/presentation/reminder_lead_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ProgramSearchPanel extends StatelessWidget {
  const ProgramSearchPanel({
    super.key,
    required this.schedule,
    this.onOpenChannel,
  });

  final ScheduleController schedule;
  final ValueChanged<EpgProgramHit>? onOpenChannel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: schedule,
      builder: (context, _) {
        switch (schedule.searchPhase) {
          case ScheduleSearchPhase.idle:
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Escriba al menos 2 caracteres para buscar un programa en la guía.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          case ScheduleSearchPhase.loading:
            return const Center(child: CircularProgressIndicator());
          case ScheduleSearchPhase.failure:
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  schedule.searchMessage ??
                      'No se pudo buscar en la guía. Inténtelo de nuevo.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          case ScheduleSearchPhase.ready:
            if (schedule.programHits.isEmpty) {
              return const Center(
                child: Text(
                  'No encontramos ese programa en la guía disponible.',
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: schedule.programHits.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final hit = schedule.programHits[index];
                return ProgramHitTile(
                  hit: hit,
                  schedule: schedule,
                  onOpenChannel: onOpenChannel,
                );
              },
            );
        }
      },
    );
  }
}

class ProgramHitTile extends StatelessWidget {
  const ProgramHitTile({
    super.key,
    required this.hit,
    required this.schedule,
    this.onOpenChannel,
  });

  final EpgProgramHit hit;
  final ScheduleController schedule;
  final ValueChanged<EpgProgramHit>? onOpenChannel;

  @override
  Widget build(BuildContext context) {
    final status = hit.resolvedStatus();
    final statusLabel =
        hit.statusLabel ??
        switch (status) {
          ProgramAirStatus.upcoming => UiText.programUpcoming,
          ProgramAirStatus.live => UiText.programLive,
          ProgramAirStatus.ended => UiText.programEnded,
        };
    final start = hit.startAt?.toLocal();
    final end = hit.endAt?.toLocal();
    final time = start == null ? '--:--' : DateFormat('HH:mm').format(start);
    final endTime = end == null ? null : DateFormat('HH:mm').format(end);
    final date = start == null
        ? ''
        : DateFormat('EEE d MMM').format(start);
    final statusColor = switch (status) {
      ProgramAirStatus.live => CotasColors.secondary,
      ProgramAirStatus.upcoming => CotasColors.brandBlueBright,
      ProgramAirStatus.ended => CotasColors.onSurfaceVariant,
    };

    return Material(
      color: CotasColors.surfaceHigh,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpenChannel == null ? null : () => onOpenChannel!(hit),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 84,
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          CotasColors.brandBlue.withValues(alpha: 0.28),
                          CotasColors.surface,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: CotasColors.brandBlueBright.withValues(
                          alpha: 0.4,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          time,
                          style: const TextStyle(
                            color: CotasColors.brandBlueBright,
                            fontWeight: FontWeight.w900,
                            fontSize: 24,
                            height: 1,
                            letterSpacing: -0.6,
                          ),
                        ),
                        if (endTime != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            endTime,
                            style: const TextStyle(
                              color: CotasColors.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        if (date.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            date,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: CotasColors.onSurfaceVariant,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: statusColor.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                statusLabel,
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                            Text(
                              hit.channelName,
                              style: const TextStyle(
                                color: CotasColors.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          hit.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            height: 1.25,
                          ),
                        ),
                        if (hit.description != null &&
                            hit.description!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            hit.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: CotasColors.onSurface.withValues(
                                alpha: 0.65,
                              ),
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: status == ProgramAirStatus.ended
                      ? null
                      : () => _schedule(context),
                  icon: const Icon(Icons.alarm_add_outlined),
                  label: Text(UiText.scheduleReminder),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _schedule(BuildContext context) async {
    final lead = await showReminderLeadDialog(context);
    if (lead == null || !context.mounted) {
      return;
    }
    await schedule.scheduleFromHit(hit, leadTime: lead);
    if (!context.mounted) {
      return;
    }
    showReminderScheduledHint(context);
  }
}
