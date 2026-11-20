import 'dart:async';

import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/error/app_failure.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_repository.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/catalog/presentation/widgets/catalog_poster.dart';
import 'package:appcotasiptv/features/playback/application/playback_controller.dart';
import 'package:appcotasiptv/features/playback/domain/playback_models.dart';
import 'package:appcotasiptv/features/playback/presentation/player_page.dart';
import 'package:appcotasiptv/features/schedule/application/schedule_controller.dart';
import 'package:appcotasiptv/features/schedule/presentation/reminder_lead_dialog.dart';
import 'package:flutter/material.dart';

/// Ficha de canal en vivo: logo, reproducir y guía EPG debajo (sin abrir el player al entrar).
class ChannelDetailPage extends StatefulWidget {
  const ChannelDetailPage({
    super.key,
    required this.channel,
    required this.catalog,
    required this.playback,
    this.schedule,
  });

  final CatalogItem channel;
  final CatalogRepository catalog;
  final PlaybackController playback;
  final ScheduleController? schedule;

  @override
  State<ChannelDetailPage> createState() => _ChannelDetailPageState();
}

class _ChannelDetailPageState extends State<ChannelDetailPage> {
  static const _refreshEvery = Duration(seconds: 90);
  static const _pageInset = EdgeInsets.fromLTRB(20, 16, 20, 32);
  static const _textStyle = TextStyle(
    color: CotasColors.onSurfaceVariant,
    height: 1.45,
    fontSize: 15,
  );

  bool _loading = true;
  String? _error;
  ChannelEpgGuide? _guide;
  Timer? _refreshTimer;
  Timer? _tickTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _refreshTimer = Timer.periodic(_refreshEvery, (_) => _load(silent: true));
    _tickTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _guide?.now != null) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _tickTimer?.cancel();
    super.dispose();
  }

  Future<void> _remind(EpgProgram program) async {
    final schedule = widget.schedule;
    if (schedule == null) {
      return;
    }
    final lead = await showReminderLeadDialog(context);
    if (lead == null || !mounted) {
      return;
    }
    await schedule.scheduleFromChannelProgram(
      channelId: widget.channel.id,
      channelName: widget.channel.name,
      programId: program.id,
      programTitle: program.title,
      startAt: program.startAt,
      endAt: program.endAt,
      leadTime: lead,
    );
    if (!mounted) {
      return;
    }
    showReminderScheduledHint(context);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final guide = await widget.catalog.channelEpg(widget.channel.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _guide = guide;
        _loading = false;
        _error = null;
      });
    } on AppFailure catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        if (!silent || _guide == null) {
          _error = error.userMessage.isEmpty
              ? UiText.channelEpgError
              : error.userMessage;
        }
      });
    }
  }

  void _play() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayerPage(
          controller: widget.playback,
          request: PlaybackRequest.fromCatalogItem(widget.channel),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('channel-detail'),
      backgroundColor: CotasColors.background,
      body: RefreshIndicator(
        color: CotasColors.brandBlue,
        onRefresh: () => _load(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 220,
              backgroundColor: Colors.black,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    CatalogPoster(
                      imageUrl: widget.channel.imageUrl,
                      borderRadius: BorderRadius.zero,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x66000000), Color(0xF2000000)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: _pageInset,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white24),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: CatalogPoster(
                            imageUrl: widget.channel.imageUrl,
                            memCacheWidth: 160,
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: CotasColors.secondary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  UiText.channelLiveBadge,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                widget.channel.name,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      height: 1.2,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      key: const Key('channel-play'),
                      onPressed: _play,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(UiText.playNow),
                      style: FilledButton.styleFrom(
                        backgroundColor: CotasColors.secondary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      UiText.channelGuide,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_loading && _guide == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_error != null && _guide == null)
                      _EpgMessage(
                        message: _error!,
                        onRetry: () => _load(),
                      )
                    else if (_guide == null || _guide!.isEmpty)
                      _EpgMessage(message: UiText.channelEpgEmpty)
                    else ...[
                      if (_guide!.now != null)
                        _NowCard(
                          program: _guide!.now!,
                          onRemind: widget.schedule == null
                              ? null
                              : () => _remind(_guide!.now!),
                        ),
                      if (_guide!.next != null) ...[
                        const SizedBox(height: 10),
                        _NextCard(
                          program: _guide!.next!,
                          onRemind: widget.schedule == null
                              ? null
                              : () => _remind(_guide!.next!),
                        ),
                      ],
                      if (_guide!.items.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          UiText.channelSchedule,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: CotasColors.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 8),
                        ..._guide!.items.map(
                          (program) => _ScheduleTile(
                            program: program,
                            isNow: _guide!.now?.id == program.id,
                            onRemind: widget.schedule == null
                                ? null
                                : () => _remind(program),
                          ),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: const TextStyle(color: CotasColors.error),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EpgMessage extends StatelessWidget {
  const _EpgMessage({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: CotasColors.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.calendar_view_day_outlined,
              color: CotasColors.outline,
              size: 32,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: _ChannelDetailPageState._textStyle,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 14),
              TextButton(onPressed: onRetry, child: Text(UiText.retry)),
            ],
          ],
        ),
      ),
    );
  }
}

class _NowCard extends StatelessWidget {
  const _NowCard({required this.program, this.onRemind});

  final EpgProgram program;
  final VoidCallback? onRemind;

  @override
  Widget build(BuildContext context) {
    final progress = program.progressPercent();
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B2A4A), Color(0xFF121212)],
        ),
        border: Border.all(color: CotasColors.brandBlue.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFF3B30),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  UiText.channelNow,
                  style: const TextStyle(
                    color: CotasColors.brandBlueBright,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 0.4,
                  ),
                ),
                const Spacer(),
                Text(
                  _formatRange(program),
                  style: const TextStyle(
                    color: CotasColors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              program.title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
                height: 1.25,
              ),
            ),
            if (program.description != null &&
                program.description!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                program.description!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: _ChannelDetailPageState._textStyle.copyWith(fontSize: 13),
              ),
            ],
            if (progress != null) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress / 100,
                  minHeight: 5,
                  backgroundColor: Colors.white12,
                  color: CotasColors.brandBlue,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$progress%',
                style: const TextStyle(
                  color: CotasColors.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
            if (onRemind != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onRemind,
                  icon: const Icon(Icons.alarm_add_outlined, size: 18),
                  label: Text(UiText.scheduleReminder),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NextCard extends StatelessWidget {
  const _NextCard({required this.program, this.onRemind});

  final EpgProgram program;
  final VoidCallback? onRemind;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: CotasColors.surfaceHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            const Icon(
              Icons.skip_next_rounded,
              color: CotasColors.brandBlueBright,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    UiText.channelNext,
                    style: const TextStyle(
                      color: CotasColors.onSurfaceVariant,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    program.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _formatRange(program),
              style: const TextStyle(
                color: CotasColors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            if (onRemind != null)
              IconButton(
                tooltip: UiText.scheduleReminder,
                onPressed: onRemind,
                icon: const Icon(Icons.alarm_add_outlined),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({
    required this.program,
    required this.isNow,
    this.onRemind,
  });

  final EpgProgram program;
  final bool isNow;
  final VoidCallback? onRemind;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isNow
              ? CotasColors.brandBlue.withValues(alpha: 0.12)
              : CotasColors.surfaceHigh,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isNow
                ? CotasColors.brandBlue.withValues(alpha: 0.35)
                : Colors.white10,
          ),
        ),
        child: ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: SizedBox(
            width: 52,
            child: Text(
              _formatClock(program.startAt) ??
                  (program.start?.trim().isNotEmpty == true
                      ? program.start!
                      : '--:--'),
              style: TextStyle(
                color: isNow
                    ? CotasColors.brandBlueBright
                    : CotasColors.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          title: Text(
            program.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: isNow ? FontWeight.w800 : FontWeight.w600,
              color: Colors.white,
              fontSize: 14,
            ),
          ),
          subtitle: program.description == null ||
                  program.description!.trim().isEmpty
              ? null
              : Text(
                  program.description!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _ChannelDetailPageState._textStyle.copyWith(fontSize: 12),
                ),
          trailing: onRemind == null
              ? null
              : IconButton(
                  tooltip: UiText.scheduleReminder,
                  onPressed: onRemind,
                  icon: const Icon(Icons.alarm_add_outlined),
                ),
        ),
      ),
    );
  }
}

String _formatRange(EpgProgram program) {
  final start = _formatClock(program.startAt);
  final end = _formatClock(program.endAt);
  if (start != null && end != null) {
    return '$start – $end';
  }
  final rawStart = program.start?.trim();
  final rawEnd = program.end?.trim();
  if (rawStart != null &&
      rawStart.isNotEmpty &&
      rawEnd != null &&
      rawEnd.isNotEmpty) {
    return '$rawStart – $rawEnd';
  }
  return start ?? rawStart ?? '';
}

String? _formatClock(DateTime? utc) {
  if (utc == null) {
    return null;
  }
  final local = utc.toLocal();
  final h = local.hour.toString().padLeft(2, '0');
  final m = local.minute.toString().padLeft(2, '0');
  return '$h:$m';
}
