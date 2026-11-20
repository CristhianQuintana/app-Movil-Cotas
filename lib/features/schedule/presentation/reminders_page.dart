import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/schedule/application/schedule_controller.dart';
import 'package:appcotasiptv/features/schedule/domain/schedule_models.dart';
import 'package:appcotasiptv/features/schedule/presentation/reminder_lead_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum _AgendaScope { day, week, month }

/// Agenda de recordatorios: vista Día / Semana / Mes con lista tipo calendario.
class RemindersPage extends StatefulWidget {
  const RemindersPage({
    super.key,
    required this.schedule,
    this.embedded = false,
    this.onOpenChannel,
  });

  final ScheduleController schedule;
  final bool embedded;
  final ValueChanged<ProgramReminder>? onOpenChannel;

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  _AgendaScope _scope = _AgendaScope.day;
  DateTime _anchor = _dateOnly(DateTime.now());

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Semana con inicio en lunes.
  static DateTime _weekStart(DateTime day) =>
      DateTime(day.year, day.month, day.day - (day.weekday - 1));

  ({DateTime start, DateTime end}) _range() {
    switch (_scope) {
      case _AgendaScope.day:
        return (
          start: _anchor,
          end: DateTime(_anchor.year, _anchor.month, _anchor.day + 1),
        );
      case _AgendaScope.week:
        final start = _weekStart(_anchor);
        return (
          start: start,
          end: DateTime(start.year, start.month, start.day + 7),
        );
      case _AgendaScope.month:
        return (
          start: DateTime(_anchor.year, _anchor.month, 1),
          end: DateTime(_anchor.year, _anchor.month + 1, 1),
        );
    }
  }

  void _shift(int direction) {
    setState(() {
      switch (_scope) {
        case _AgendaScope.day:
          _anchor = DateTime(_anchor.year, _anchor.month, _anchor.day + direction);
        case _AgendaScope.week:
          _anchor = DateTime(
            _anchor.year,
            _anchor.month,
            _anchor.day + 7 * direction,
          );
        case _AgendaScope.month:
          _anchor = DateTime(_anchor.year, _anchor.month + direction, 1);
      }
    });
  }

  /// Selecciona un día sin cambiar el alcance (semana/mes se mantienen).
  void _selectDay(DateTime day) {
    setState(() => _anchor = _dateOnly(day));
  }

  String _periodLabel(MaterialLocalizations loc) {
    final range = _range();
    switch (_scope) {
      case _AgendaScope.day:
        return _capitalize(loc.formatFullDate(_anchor));
      case _AgendaScope.week:
        final last = DateTime(
          range.end.year,
          range.end.month,
          range.end.day - 1,
        );
        return '${loc.formatShortDate(range.start)} – ${loc.formatShortDate(last)}';
      case _AgendaScope.month:
        return _capitalize(loc.formatMonthYear(_anchor));
    }
  }

  static String _capitalize(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  Future<void> _editLead(ProgramReminder reminder) async {
    final lead = await showReminderLeadDialog(
      context,
      initial: reminder.leadTime,
      title: UiText.reminderLead,
    );
    if (lead == null || lead == reminder.leadTime) {
      return;
    }
    await widget.schedule.updateLeadTime(reminder.id, lead);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.schedule,
      builder: (context, _) {
        final all =
            widget.schedule.reminders
                .where((item) => item.state == ReminderState.scheduled)
                .toList()
              ..sort(_compareByStart);
        final range = _range();
        final inRange = <ProgramReminder>[];
        final undated = <ProgramReminder>[];
        for (final item in all) {
          final start = item.startAt?.toLocal();
          if (start == null) {
            undated.add(item);
          } else if (!start.isBefore(range.start) && start.isBefore(range.end)) {
            inRange.add(item);
          }
        }
        final byDay = <DateTime, List<ProgramReminder>>{};
        for (final item in all) {
          final start = item.startAt?.toLocal();
          if (start != null) {
            byDay.putIfAbsent(_dateOnly(start), () => []).add(item);
          }
        }

        final content = _buildContent(
          context,
          allEmpty: all.isEmpty,
          inRange: inRange,
          undated: undated,
          countsByDay: {
            for (final entry in byDay.entries) entry.key: entry.value.length,
          },
        );

        final today = _dateOnly(DateTime.now());
        final body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AgendaHeader(
              scope: _scope,
              label: _periodLabel(MaterialLocalizations.of(context)),
              highlightLabel: _scope == _AgendaScope.day && _sameDay(_anchor, today),
              onScope: (value) => setState(() {
                _scope = value;
                if (value == _AgendaScope.month) {
                  _anchor = DateTime(_anchor.year, _anchor.month, 1);
                }
              }),
              onPrevious: () => _shift(-1),
              onNext: () => _shift(1),
            ),
            Expanded(child: content),
          ],
        );

        if (widget.embedded) {
          return Column(
            key: const Key('reminders-page'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  UiText.myReminders,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                  ),
                ),
              ),
              Expanded(child: body),
            ],
          );
        }

        return Scaffold(
          key: const Key('reminders-page'),
          backgroundColor: CotasColors.background,
          appBar: AppBar(title: Text(UiText.myReminders)),
          body: body,
        );
      },
    );
  }

  static int _compareByStart(ProgramReminder a, ProgramReminder b) {
    final sa = a.startAt;
    final sb = b.startAt;
    if (sa == null && sb == null) {
      return 0;
    }
    if (sa == null) {
      return 1;
    }
    if (sb == null) {
      return -1;
    }
    return sa.compareTo(sb);
  }

  Widget _buildContent(
    BuildContext context, {
    required bool allEmpty,
    required List<ProgramReminder> inRange,
    required List<ProgramReminder> undated,
    required Map<DateTime, int> countsByDay,
  }) {
    if (allEmpty) {
      return _EmptyAgenda(message: UiText.reminderEmpty);
    }
    final loc = MaterialLocalizations.of(context);
    final today = _dateOnly(DateTime.now());
    final range = _range();

    // En semana/mes solo lista el día seleccionado (sin saltar de pestaña).
    final visible = _scope == _AgendaScope.day
        ? inRange
        : inRange
            .where(
              (item) =>
                  item.startAt != null &&
                  _sameDay(item.startAt!.toLocal(), _anchor),
            )
            .toList(growable: false);

    final groups = <DateTime, List<ProgramReminder>>{};
    for (final item in visible) {
      groups
          .putIfAbsent(_dateOnly(item.startAt!.toLocal()), () => [])
          .add(item);
    }
    final days = groups.keys.toList()..sort();

    final children = <Widget>[
      if (_scope == _AgendaScope.week)
        _WeekStrip(
          start: range.start,
          anchor: _anchor,
          today: today,
          counts: countsByDay,
          onSelect: _selectDay,
        ),
      if (_scope == _AgendaScope.month)
        _MonthGrid(
          month: range.start,
          anchor: _anchor,
          today: today,
          counts: countsByDay,
          onSelect: _selectDay,
        ),
      if (visible.isEmpty && (_scope != _AgendaScope.day || undated.isEmpty))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 36),
          child: _EmptyAgenda(
            message: UiText.reminderAgendaEmptyPeriod,
            compact: true,
          ),
        ),
      for (final day in days) ...[
        _DayHeader(
          label: _capitalize(loc.formatMediumDate(day)),
          isToday: _sameDay(day, today),
          count: groups[day]!.length,
        ),
        for (final reminder in groups[day]!)
          _ReminderTile(
            reminder: reminder,
            onEditLead: () => _editLead(reminder),
            onDelete: () => widget.schedule.cancel(reminder.id),
            onOpenChannel: widget.onOpenChannel == null
                ? null
                : () => widget.onOpenChannel!(reminder),
          ),
      ],
      if (_scope == _AgendaScope.day && undated.isNotEmpty) ...[
        _DayHeader(
          label: UiText.reminderNoDate,
          isToday: false,
          count: undated.length,
        ),
        for (final reminder in undated)
          _ReminderTile(
            reminder: reminder,
            onEditLead: () => _editLead(reminder),
            onDelete: () => widget.schedule.cancel(reminder.id),
            onOpenChannel: widget.onOpenChannel == null
                ? null
                : () => widget.onOpenChannel!(reminder),
          ),
      ],
    ];

    return ListView(
      key: const Key('reminders-agenda-list'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: children,
    );
  }
}

class _AgendaHeader extends StatelessWidget {
  const _AgendaHeader({
    required this.scope,
    required this.label,
    required this.highlightLabel,
    required this.onScope,
    required this.onPrevious,
    required this.onNext,
  });

  final _AgendaScope scope;
  final String label;
  final bool highlightLabel;
  final ValueChanged<_AgendaScope> onScope;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SegmentedButton<_AgendaScope>(
              key: const Key('reminders-scope'),
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                backgroundColor: CotasColors.surfaceHigh,
                foregroundColor: CotasColors.onSurfaceVariant,
                selectedBackgroundColor: CotasColors.brandBlue,
                selectedForegroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
              segments: [
                ButtonSegment(
                  value: _AgendaScope.day,
                  label: Text(UiText.reminderAgendaDay),
                ),
                ButtonSegment(
                  value: _AgendaScope.week,
                  label: Text(UiText.reminderAgendaWeek),
                ),
                ButtonSegment(
                  value: _AgendaScope.month,
                  label: Text(UiText.reminderAgendaMonth),
                ),
              ],
              selected: {scope},
              onSelectionChanged: (value) => onScope(value.first),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              IconButton(
                key: const Key('reminders-prev'),
                onPressed: onPrevious,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: highlightLabel
                        ? CotasColors.brandBlueBright
                        : CotasColors.onSurface,
                  ),
                ),
              ),
              IconButton(
                key: const Key('reminders-next'),
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.start,
    required this.anchor,
    required this.today,
    required this.counts,
    required this.onSelect,
  });

  final DateTime start;
  final DateTime anchor;
  final DateTime today;
  final Map<DateTime, int> counts;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final loc = MaterialLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: _DayCell(
                day: DateTime(start.year, start.month, start.day + i),
                caption: loc.narrowWeekdays[(i + 1) % 7],
                today: today,
                anchor: anchor,
                count: counts[DateTime(start.year, start.month, start.day + i)] ??
                    0,
                onTap: onSelect,
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.anchor,
    required this.today,
    required this.counts,
    required this.onSelect,
  });

  final DateTime month;
  final DateTime anchor;
  final DateTime today;
  final Map<DateTime, int> counts;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final loc = MaterialLocalizations.of(context);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = DateTime(month.year, month.month, 1).weekday - 1;
    final cells = <Widget>[
      for (var i = 0; i < 7; i++)
        Center(
          child: Text(
            loc.narrowWeekdays[(i + 1) % 7],
            style: const TextStyle(
              color: CotasColors.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      for (var i = 0; i < leading; i++) const SizedBox.shrink(),
      for (var d = 1; d <= daysInMonth; d++)
        _DayCell(
          day: DateTime(month.year, month.month, d),
          today: today,
          anchor: anchor,
          count: counts[DateTime(month.year, month.month, d)] ?? 0,
          onTap: onSelect,
          compact: true,
        ),
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
      decoration: BoxDecoration(
        color: CotasColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 7,
        // Celdas más altas para evitar overflow del círculo + punto.
        childAspectRatio: 0.72,
        children: cells,
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.today,
    required this.anchor,
    required this.count,
    required this.onTap,
    this.caption,
    this.compact = false,
  });

  final DateTime day;
  final DateTime today;
  final DateTime anchor;
  final int count;
  final String? caption;
  final bool compact;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final isToday = day == today;
    final selected = day == anchor;
    final circle = compact ? 28.0 : 32.0;
    return InkWell(
      key: Key('agenda-day-${day.year}-${day.month}-${day.day}'),
      borderRadius: BorderRadius.circular(14),
      onTap: () => onTap(day),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: compact ? 2 : 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (caption != null) ...[
                Text(
                  caption!,
                  style: const TextStyle(
                    color: CotasColors.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Container(
                width: circle,
                height: circle,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? CotasColors.brandBlue
                      : isToday
                      ? CotasColors.brandBlue.withValues(alpha: 0.22)
                      : Colors.transparent,
                  border: isToday && !selected
                      ? Border.all(color: CotasColors.brandBlueBright, width: 1.5)
                      : null,
                ),
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    color: selected
                        ? Colors.white
                        : isToday
                        ? CotasColors.brandBlueBright
                        : CotasColors.onSurface,
                    fontWeight: selected || isToday
                        ? FontWeight.w800
                        : FontWeight.w500,
                    fontSize: compact ? 12 : 13,
                  ),
                ),
              ),
              SizedBox(height: compact ? 2 : 3),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: count > 0 ? CotasColors.secondary : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({
    required this.label,
    required this.isToday,
    required this.count,
  });

  final String label;
  final bool isToday;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: isToday ? CotasColors.secondary : CotasColors.brandBlue,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: isToday
                    ? CotasColors.brandBlueBright
                    : CotasColors.onSurface,
              ),
            ),
          ),
          Text(
            '$count',
            style: const TextStyle(
              color: CotasColors.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    required this.reminder,
    required this.onEditLead,
    required this.onDelete,
    this.onOpenChannel,
  });

  final ProgramReminder reminder;
  final VoidCallback onEditLead;
  final VoidCallback onDelete;
  final VoidCallback? onOpenChannel;

  @override
  Widget build(BuildContext context) {
    final start = reminder.startAt?.toLocal();
    final end = reminder.endAt?.toLocal();
    final time = start == null ? '--:--' : DateFormat('HH:mm').format(start);
    final endText = end == null ? null : DateFormat('HH:mm').format(end);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: CotasColors.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 58,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        time,
                        style: const TextStyle(
                          color: CotasColors.brandBlueBright,
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                          letterSpacing: -0.4,
                        ),
                      ),
                      if (endText != null)
                        Text(
                          endText,
                          style: const TextStyle(
                            color: CotasColors.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.programTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        reminder.channelName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: CotasColors.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: Key('reminder-delete-${reminder.id}'),
                  tooltip: UiText.reminderCancel,
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  color: CotasColors.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  ActionChip(
                    key: Key('reminder-lead-${reminder.id}'),
                    avatar: const Icon(
                      Icons.alarm_rounded,
                      size: 16,
                      color: CotasColors.brandBlueBright,
                    ),
                    label: Text(
                      '${UiText.reminderLead}: '
                      '${reminderLeadShortLabel(reminder.leadTime)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    backgroundColor: CotasColors.surface,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: onEditLead,
                  ),
                  const Spacer(),
                  if (onOpenChannel != null)
                    FilledButton.tonalIcon(
                      key: Key('reminder-open-${reminder.id}'),
                      onPressed: onOpenChannel,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: const Icon(Icons.live_tv_outlined, size: 18),
                      label: Text(UiText.reminderOpenChannel),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyAgenda extends StatelessWidget {
  const _EmptyAgenda({required this.message, this.compact = false});

  final String message;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.event_available_outlined,
          size: 40,
          color: CotasColors.outline,
        ),
        const SizedBox(height: 10),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: CotasColors.onSurfaceVariant),
        ),
      ],
    );
    if (compact) {
      return column;
    }
    return Center(
      child: Padding(padding: const EdgeInsets.all(24), child: column),
    );
  }
}
