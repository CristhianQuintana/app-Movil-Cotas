import 'dart:async';
import 'dart:math' as math;

import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_repository.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/catalog/presentation/widgets/catalog_poster.dart';
import 'package:appcotasiptv/features/schedule/application/schedule_controller.dart';
import 'package:appcotasiptv/features/schedule/domain/schedule_models.dart';
import 'package:appcotasiptv/features/schedule/presentation/reminder_lead_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Guía TV tipo grilla (estilo XUI): días, regla de horas, canales y programas.
class TvGuidePanel extends StatefulWidget {
  const TvGuidePanel({
    super.key,
    required this.channels,
    required this.categories,
    required this.catalog,
    required this.schedule,
    required this.onOpenChannel,
    this.onLoadMoreChannels,
    this.hasMoreChannels = false,
    this.loadingChannels = false,
  });

  final List<CatalogItem> channels;
  final List<CatalogCategory> categories;
  final CatalogRepository catalog;
  final ScheduleController schedule;
  final ValueChanged<CatalogItem> onOpenChannel;
  final VoidCallback? onLoadMoreChannels;
  final bool hasMoreChannels;
  final bool loadingChannels;

  @override
  State<TvGuidePanel> createState() => _TvGuidePanelState();
}

class _TvGuidePanelState extends State<TvGuidePanel> {
  static const _pxPerMinute = 2.4;
  static const _rowHeight = 72.0;
  static const _channelWidth = 118.0;
  static const _timeHeaderHeight = 36.0;
  static const _batchSize = 20;

  late DateTime _selectedDay;
  late final ScrollController _vChannels;
  late final ScrollController _vGrid;
  late final ScrollController _hScroll;

  bool _syncingV = false;

  final Map<String, ChannelEpgGuide> _guides = {};
  final Set<String> _loadingIds = {};
  String? _error;
  bool _initialLoading = true;
  Timer? _nowTicker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _selectedDay = _dateOnly(DateTime.now());
    _vChannels = ScrollController()..addListener(_onChannelsScroll);
    _vGrid = ScrollController()..addListener(_onGridVScroll);
    _hScroll = ScrollController();
    _nowTicker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_bootstrap());
    });
  }

  @override
  void didUpdateWidget(covariant TvGuidePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameChannelIds(oldWidget.channels, widget.channels)) {
      unawaited(_ensureGuidesLoaded());
    }
  }

  static bool _sameChannelIds(List<CatalogItem> a, List<CatalogItem> b) {
    if (identical(a, b)) {
      return true;
    }
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) {
        return false;
      }
    }
    return true;
  }

  @override
  void dispose() {
    _nowTicker?.cancel();
    _vChannels.dispose();
    _vGrid.dispose();
    _hScroll.dispose();
    super.dispose();
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  DateTime get _dayStart => _selectedDay;
  DateTime get _dayEnd => _selectedDay.add(const Duration(days: 1));
  double get _dayWidth => 24 * 60 * _pxPerMinute;

  String? _categoryName(CatalogItem channel) {
    final id = channel.categoryId;
    if (id == null || id.isEmpty) {
      return null;
    }
    for (final category in widget.categories) {
      if (category.id == id) {
        return category.name;
      }
    }
    return null;
  }

  Future<void> _bootstrap() async {
    await _ensureGuidesLoaded();
    if (!mounted) {
      return;
    }
    setState(() => _initialLoading = false);
    _scrollToNow();
  }

  Future<void> _ensureGuidesLoaded() async {
    final missing = widget.channels
        .where((channel) => !_guides.containsKey(channel.id))
        .where((channel) => !_loadingIds.contains(channel.id))
        .map((channel) => channel.id)
        .toList(growable: false);
    if (missing.isEmpty) {
      return;
    }
    for (var i = 0; i < missing.length; i += _batchSize) {
      final chunk = missing.sublist(
        i,
        math.min(i + _batchSize, missing.length),
      );
      await _loadBatch(chunk);
    }
  }

  Future<void> _loadBatch(List<String> streamIds) async {
    if (streamIds.isEmpty) {
      return;
    }
    setState(() {
      _loadingIds.addAll(streamIds);
      _error = null;
    });
    try {
      final batch = await widget.catalog.liveEpgBatch(streamIds, limit: 50);
      if (!mounted) {
        return;
      }
      setState(() {
        for (final guide in batch.channels) {
          _guides[guide.streamId] = guide;
        }
        for (final id in streamIds) {
          _guides.putIfAbsent(
            id,
            () => ChannelEpgGuide(
              streamId: id,
              generatedAt: DateTime.now().toUtc(),
            ),
          );
        }
        _loadingIds.removeAll(streamIds);
      });
    } on AppFailure catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingIds.removeAll(streamIds);
        _error = error.userMessage;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingIds.removeAll(streamIds);
        _error = UiText.channelEpgError;
      });
    }
  }

  Future<void> _reload() async {
    setState(() {
      _guides.clear();
      _initialLoading = true;
      _error = null;
    });
    await _ensureGuidesLoaded();
    if (mounted) {
      setState(() => _initialLoading = false);
      _scrollToNow();
    }
  }

  void _scrollToNow() {
    if (!_sameDay(_selectedDay, _dateOnly(_now))) {
      return;
    }
    final minutes = _now.difference(_dayStart).inMinutes - 30;
    final offset = (minutes * _pxPerMinute).clamp(0.0, _dayWidth);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_hScroll.hasClients) {
        return;
      }
      final target = offset.clamp(0.0, _hScroll.position.maxScrollExtent);
      _hScroll.jumpTo(target);
    });
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _onChannelsScroll() {
    if (_syncingV || !_vGrid.hasClients) {
      return;
    }
    _syncingV = true;
    _vGrid.jumpTo(
      _vChannels.offset.clamp(0.0, _vGrid.position.maxScrollExtent),
    );
    _syncingV = false;
    _maybeLoadMore();
  }

  void _onGridVScroll() {
    if (_syncingV || !_vChannels.hasClients) {
      return;
    }
    _syncingV = true;
    _vChannels.jumpTo(
      _vGrid.offset.clamp(0.0, _vChannels.position.maxScrollExtent),
    );
    _syncingV = false;
    _maybeLoadMore();
  }

  void _maybeLoadMore() {
    if (!widget.hasMoreChannels || widget.loadingChannels) {
      return;
    }
    if (!_vChannels.hasClients) {
      return;
    }
    if (_vChannels.position.pixels >=
        _vChannels.position.maxScrollExtent - 120) {
      widget.onLoadMoreChannels?.call();
    }
  }

  List<EpgProgram> _programsForDay(ChannelEpgGuide? guide) {
    if (guide == null) {
      return const [];
    }
    final seen = <String>{};
    final out = <EpgProgram>[];
    void consider(EpgProgram? program) {
      if (program == null || program.startAt == null || program.endAt == null) {
        return;
      }
      final start = program.startAt!.toLocal();
      final end = program.endAt!.toLocal();
      if (!end.isAfter(_dayStart) || !start.isBefore(_dayEnd)) {
        return;
      }
      if (seen.add(program.id)) {
        out.add(program);
      }
    }

    for (final item in guide.items) {
      consider(item);
    }
    consider(guide.now);
    consider(guide.next);
    out.sort((a, b) => a.startAt!.compareTo(b.startAt!));
    return out;
  }

  Future<void> _onProgramTap({
    required CatalogItem channel,
    required EpgProgram program,
  }) async {
    final status = _statusOf(program);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: CotasColors.surfaceHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final start = program.startAt?.toLocal();
        final end = program.endAt?.toLocal();
        final range = start == null
            ? UiText.notAvailable
            : end == null
            ? DateFormat('HH:mm').format(start)
            : '${DateFormat('HH:mm').format(start)} – ${DateFormat('HH:mm').format(end)}';
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  program.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${channel.name} · $range',
                  style: const TextStyle(color: CotasColors.onSurfaceVariant),
                ),
                if (program.description?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 10),
                  Text(
                    program.description!,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(height: 1.35),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onOpenChannel(channel);
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(UiText.playNow),
                ),
                if (status != ProgramAirStatus.ended) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(context);
                      final lead = await showReminderLeadDialog(this.context);
                      if (lead == null) {
                        return;
                      }
                      await widget.schedule.scheduleFromChannelProgram(
                        channelId: channel.id,
                        channelName: channel.name,
                        programId: program.id,
                        programTitle: program.title,
                        startAt: program.startAt,
                        endAt: program.endAt,
                        leadTime: lead,
                      );
                      if (mounted) {
                        showReminderScheduledHint(this.context);
                      }
                    },
                    icon: const Icon(Icons.alarm_add_outlined),
                    label: Text(UiText.scheduleReminder),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  ProgramAirStatus _statusOf(EpgProgram program) {
    final start = program.startAt;
    final end = program.endAt;
    final at = _now.toUtc();
    if (start != null && end != null) {
      if (at.isBefore(start)) {
        return ProgramAirStatus.upcoming;
      }
      if (at.isBefore(end)) {
        return ProgramAirStatus.live;
      }
      return ProgramAirStatus.ended;
    }
    return ProgramAirStatus.ended;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.channels.isEmpty && widget.loadingChannels) {
      return const Center(child: CircularProgressIndicator());
    }
    if (widget.channels.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            UiText.tvGuideNoChannels,
            textAlign: TextAlign.center,
            style: const TextStyle(color: CotasColors.onSurfaceVariant),
          ),
        ),
      );
    }

    return Column(
      key: const Key('tv-guide-panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DateStrip(
          selected: _selectedDay,
          today: _dateOnly(_now),
          onSelect: (day) {
            setState(() => _selectedDay = day);
            _scrollToNow();
          },
        ),
        if (_error != null)
          MaterialBanner(
            content: Text(_error!),
            actions: [
              TextButton(onPressed: _reload, child: Text(UiText.retry)),
            ],
          ),
        Expanded(
          child: _initialLoading && _guides.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : _buildGrid(),
        ),
      ],
    );
  }

  Widget _buildGrid() {
    final slots = <DateTime>[
      for (var m = 0; m < 24 * 60; m += 30) _dayStart.add(Duration(minutes: m)),
    ];
    final nowOffset = _sameDay(_selectedDay, _dateOnly(_now))
        ? _now.difference(_dayStart).inMinutes * _pxPerMinute
        : null;
    final rowCount =
        widget.channels.length + (widget.loadingChannels ? 1 : 0);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: _channelWidth,
          child: Column(
            children: [
              Container(
                height: _timeHeaderHeight,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: CotasColors.surfaceHigh,
                  border: Border(
                    bottom: BorderSide(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                    right: BorderSide(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                ),
                child: Text(
                  UiText.tvGuideNow,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    color: CotasColors.brandBlueBright,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: _vChannels,
                  itemExtent: _rowHeight,
                  itemCount: rowCount,
                  itemBuilder: (context, index) {
                    if (index >= widget.channels.length) {
                      return const Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    }
                    final channel = widget.channels[index];
                    return _ChannelCell(
                      channel: channel,
                      category: _categoryName(channel),
                      onTap: () => widget.onOpenChannel(channel),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            controller: _hScroll,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: _dayWidth,
              child: Column(
                children: [
                  SizedBox(
                    height: _timeHeaderHeight,
                    width: _dayWidth,
                    child: Stack(
                      children: [
                        ColoredBox(
                          color: CotasColors.surfaceHigh,
                          child: Row(
                            children: [
                              for (final slot in slots)
                                SizedBox(
                                  width: 30 * _pxPerMinute,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 4),
                                      child: Text(
                                        DateFormat('HH:mm').format(slot),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: CotasColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (nowOffset != null)
                          Positioned(
                            left: nowOffset - 1,
                            top: 0,
                            bottom: 0,
                            child: Container(
                              width: 2,
                              color: CotasColors.secondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: _vGrid,
                      itemExtent: _rowHeight,
                      itemCount: rowCount,
                      itemBuilder: (context, index) {
                        if (index >= widget.channels.length) {
                          return SizedBox(
                            width: _dayWidth,
                            height: _rowHeight,
                          );
                        }
                        final channel = widget.channels[index];
                        final guide = _guides[channel.id];
                        final loading = _loadingIds.contains(channel.id);
                        final programs = _programsForDay(guide);
                        return SizedBox(
                          width: _dayWidth,
                          height: _rowHeight,
                          child: Stack(
                            clipBehavior: Clip.hardEdge,
                            children: [
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: CotasColors.surface,
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Colors.white.withValues(
                                          alpha: 0.05,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (loading)
                                const Center(
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              else if (programs.isEmpty)
                                Positioned(
                                  left: 8,
                                  top: 0,
                                  bottom: 0,
                                  child: Center(
                                    child: Text(
                                      UiText.tvGuideNoProgram,
                                      style: TextStyle(
                                        color: CotasColors.onSurfaceVariant
                                            .withValues(alpha: 0.8),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                for (final program in programs)
                                  _ProgramBlock(
                                    program: program,
                                    dayStart: _dayStart,
                                    dayEnd: _dayEnd,
                                    pxPerMinute: _pxPerMinute,
                                    rowHeight: _rowHeight,
                                    onTap: () => _onProgramTap(
                                      channel: channel,
                                      program: program,
                                    ),
                                  ),
                              if (nowOffset != null)
                                Positioned(
                                  left: nowOffset - 1,
                                  top: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 2,
                                    color: CotasColors.secondary,
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgramBlock extends StatelessWidget {
  const _ProgramBlock({
    required this.program,
    required this.dayStart,
    required this.dayEnd,
    required this.pxPerMinute,
    required this.rowHeight,
    required this.onTap,
  });

  final EpgProgram program;
  final DateTime dayStart;
  final DateTime dayEnd;
  final double pxPerMinute;
  final double rowHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final start = program.startAt!.toLocal();
    final end = program.endAt!.toLocal();
    final clippedStart = start.isBefore(dayStart) ? dayStart : start;
    final clippedEnd = end.isAfter(dayEnd) ? dayEnd : end;
    final left = clippedStart.difference(dayStart).inMinutes * pxPerMinute;
    final width = math.max(
      48.0,
      clippedEnd.difference(clippedStart).inMinutes * pxPerMinute - 3,
    );
    final now = DateTime.now();
    final isLive = !now.isBefore(start) && now.isBefore(end);
    final timeLabel = DateFormat('HH:mm').format(start);

    return Positioned(
      left: left,
      top: 4,
      width: width,
      height: rowHeight - 8,
      child: Material(
        color: isLive
            ? CotasColors.brandBlue.withValues(alpha: 0.35)
            : CotasColors.surfaceHigh,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    program.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      height: 1.2,
                      color: isLive
                          ? CotasColors.brandBlueBright
                          : CotasColors.onSurface,
                    ),
                  ),
                ),
                Text(
                  timeLabel,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: CotasColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChannelCell extends StatelessWidget {
  const _ChannelCell({
    required this.channel,
    required this.onTap,
    this.category,
  });

  final CatalogItem channel;
  final String? category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 72,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: CotasColors.surfaceHigh,
          border: Border(
            bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
            right: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 34,
                height: 34,
                child: CatalogPoster(
                  imageUrl: channel.imageUrl,
                  fit: BoxFit.contain,
                  memCacheWidth: 68,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    channel.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                      height: 1.15,
                    ),
                  ),
                  if (category != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      category!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CotasColors.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateStrip extends StatelessWidget {
  const _DateStrip({
    required this.selected,
    required this.today,
    required this.onSelect,
  });

  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final days = [for (var i = -2; i <= 4; i++) today.add(Duration(days: i))];
    return SizedBox(
      height: 52,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        scrollDirection: Axis.horizontal,
        itemCount: days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final day = days[index];
          final isSelected =
              day.year == selected.year &&
              day.month == selected.month &&
              day.day == selected.day;
          final label = _labelFor(day, today);
          return ChoiceChip(
            key: Key('tv-guide-day-${day.year}-${day.month}-${day.day}'),
            selected: isSelected,
            label: Text(label),
            selectedColor: CotasColors.brandBlue,
            backgroundColor: CotasColors.surfaceHigh,
            labelStyle: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12,
              color: isSelected ? Colors.white : CotasColors.onSurfaceVariant,
            ),
            side: BorderSide(
              color: isSelected
                  ? CotasColors.brandBlue
                  : Colors.white.withValues(alpha: 0.08),
            ),
            onSelected: (_) => onSelect(day),
          );
        },
      ),
    );
  }

  String _labelFor(DateTime day, DateTime today) {
    final diff = DateTime(day.year, day.month, day.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (diff == -1) {
      return UiText.tvGuideYesterday;
    }
    if (diff == 0) {
      return UiText.tvGuideToday;
    }
    if (diff == 1) {
      return UiText.tvGuideTomorrow;
    }
    return DateFormat('d MMM').format(day).toUpperCase();
  }
}
