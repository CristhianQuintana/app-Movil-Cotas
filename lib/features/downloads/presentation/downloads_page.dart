import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/performance/adaptive_image_manager.dart';
import 'package:appcotasiptv/core/performance/performance_config.dart';
import 'package:appcotasiptv/core/performance/performance_manager.dart';
import 'package:appcotasiptv/features/downloads/application/download_controller.dart';
import 'package:appcotasiptv/features/downloads/domain/download_models.dart';
import 'package:appcotasiptv/features/playback/domain/playback_models.dart';
import 'package:appcotasiptv/features/playback/presentation/player_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class DownloadsPage extends StatefulWidget {
  const DownloadsPage({
    super.key,
    required this.downloads,
    required this.accountUserId,
    required this.mode,
  });

  final DownloadController downloads;
  final String accountUserId;
  final String? mode;

  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

enum _DownloadStatus { all, active, paused, completed, failed }

class _DownloadsPageState extends State<DownloadsPage> {
  final _search = TextEditingController();
  _DownloadStatus _status = _DownloadStatus.all;

  @override
  void initState() {
    super.initState();
    widget.downloads.restore();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(DownloadRecord item) {
    final query = _search.text.trim().toLowerCase();
    if (query.isNotEmpty && !item.title.toLowerCase().contains(query)) {
      return false;
    }
    return switch (_status) {
      _DownloadStatus.all => true,
      _DownloadStatus.active => item.phase.isTransfer,
      _DownloadStatus.paused => item.phase == DownloadPhase.paused,
      _DownloadStatus.completed => item.phase == DownloadPhase.completed,
      _DownloadStatus.failed => item.phase == DownloadPhase.failed,
    };
  }

  Future<void> _openFilters() async {
    final next = await showModalBottomSheet<_DownloadStatus>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (context) => _DownloadFiltersSheet(initial: _status),
    );
    if (next == null || !mounted) {
      return;
    }
    setState(() => _status = next);
  }

  Future<void> _confirmDelete(DownloadRecord item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: CotasColors.surfaceHigh,
          title: Text(UiText.downloadsDeleteConfirmTitle),
          content: Text(UiText.downloadsDeleteConfirmBody(item.title)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(UiText.cancel),
            ),
            FilledButton(
              key: const Key('downloads-delete-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(UiText.downloadsDelete),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      await widget.downloads.delete(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('downloads-page'),
      backgroundColor: const Color(0xFF061426),
      appBar: AppBar(
        backgroundColor: const Color(0xFF061426),
        title: Text(UiText.downloadsTitle),
      ),
      body: ListenableBuilder(
        listenable: widget.downloads,
        builder: (context, _) {
          final items = widget.downloads.visible(
            accountUserId: widget.accountUserId,
            mode: widget.mode,
          );
          final visible = items.where(_matches).toList();
          final filtering = _search.text.trim().isNotEmpty || _status != _DownloadStatus.all;
          final filterCount = _status == _DownloadStatus.all ? 0 : 1;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        UiText.downloadsUsed(
                          formatByteSize(widget.downloads.usedBytes),
                        ),
                        key: const Key('downloads-used'),
                        style: const TextStyle(color: Color(0xFF4CD6FF)),
                      ),
                    ),
                    Text(
                      filtering
                          ? UiText.downloadsCountOf(visible.length, items.length)
                          : UiText.downloadsCount(items.length),
                      key: const Key('downloads-count'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('downloads-search'),
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: UiText.downloadsSearchHint,
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: CotasColors.surfaceHigh,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Material(
                      color: CotasColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        key: const Key('downloads-filters-button'),
                        onTap: _openFilters,
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(
                                Icons.tune_rounded,
                                color: filterCount > 0
                                    ? CotasColors.brandBlueBright
                                    : CotasColors.onSurfaceVariant,
                              ),
                              if (filterCount > 0)
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    width: 16,
                                    height: 16,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      color: CotasColors.secondary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '$filterCount',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Text(
                          UiText.downloadsEmpty,
                          key: const Key('downloads-empty'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: CotasColors.onSurfaceVariant),
                        ),
                      )
                    : visible.isEmpty
                    ? Center(
                        child: Text(
                          UiText.downloadsNoResults,
                          key: const Key('downloads-no-results'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: CotasColors.onSurfaceVariant),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = visible[index];
                          return _DownloadTile(
                            record: item,
                            onPlay: item.phase == DownloadPhase.completed
                                ? () => _play(item)
                                : null,
                            onDelete: () => _confirmDelete(item),
                            onCancel: item.phase.isTransfer ||
                                    item.phase == DownloadPhase.paused
                                ? () => widget.downloads.cancel(
                                    accountUserId: item.accountUserId,
                                    mode: item.mode,
                                    contentId: item.contentId,
                                  )
                                : null,
                            onPause: item.phase == DownloadPhase.running
                                ? () => widget.downloads.pause(item)
                                : null,
                            onResume: item.phase == DownloadPhase.paused
                                ? () => widget.downloads.resume(item)
                                : null,
                            onRetry: item.phase == DownloadPhase.failed
                                ? () => widget.downloads.retry(item)
                                : null,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _play(DownloadRecord record) {
    final path = widget.downloads.localPath(record);
    if (path == null) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayerPage(
          localPath: path,
          request: PlaybackRequest(
            contentType: PlaybackContentType.vod,
            streamId: record.contentId,
            title: record.title,
          ),
        ),
      ),
    );
  }
}

class _DownloadTile extends StatelessWidget {
  const _DownloadTile({
    required this.record,
    required this.onPlay,
    required this.onDelete,
    required this.onCancel,
    required this.onPause,
    required this.onResume,
    required this.onRetry,
  });

  final DownloadRecord record;
  final VoidCallback? onPlay;
  final VoidCallback onDelete;
  final VoidCallback? onCancel;
  final VoidCallback? onPause;
  final VoidCallback? onResume;
  final VoidCallback? onRetry;

  int _decode(BuildContext context, double logical) {
    return AdaptiveImageManager.decodeWidth(
      logicalWidth: logical,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      config: PerformanceScope.maybeOf(context)?.config ?? PerformanceConfig.high,
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = record.progress;
    final backdrop = record.backdropUrl;
    final poster = record.posterUrl;
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF102033),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              if (backdrop != null && backdrop.isNotEmpty)
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.22,
                    child: CachedNetworkImage(
                      imageUrl: backdrop,
                      fit: BoxFit.cover,
                      memCacheWidth: _decode(context, 280),
                      errorWidget: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 72,
                        height: 108,
                        child: poster != null && poster.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: poster,
                                fit: BoxFit.cover,
                                memCacheWidth: _decode(context, 72),
                                errorWidget: (_, _, _) =>
                                    const ColoredBox(color: Color(0xFF0D2036)),
                              )
                            : const ColoredBox(
                                color: Color(0xFF0D2036),
                                child: Icon(Icons.movie_outlined, color: Colors.white70),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            record.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            switch (record.phase) {
                              DownloadPhase.completed => UiText.downloadsSaved,
                              DownloadPhase.paused => UiText.downloadsPaused,
                              DownloadPhase.pending => UiText.downloadsPending,
                              DownloadPhase.failed => UiText.downloadsFailed,
                              DownloadPhase.running ||
                              DownloadPhase.cancelled => UiText.downloadsRunning,
                            },
                            style: const TextStyle(color: CotasColors.onSurfaceVariant),
                          ),
                          if (record.phase.isTransfer ||
                              record.phase == DownloadPhase.paused) ...[
                            const SizedBox(height: 4),
                            Text(
                              _amount(record),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                          ],
                          if (progress != null &&
                              (record.phase.isTransfer ||
                                  record.phase == DownloadPhase.paused)) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 6,
                                color: const Color(0xFF087BFF),
                                backgroundColor: Colors.white12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (onPlay != null)
                                _action(
                                  UiText.downloadsPlay,
                                  Icons.play_arrow_rounded,
                                  onPlay!,
                                ),
                              if (onPause != null)
                                _action(
                                  UiText.downloadsPause,
                                  Icons.pause_rounded,
                                  onPause!,
                                ),
                              if (onResume != null)
                                _action(
                                  UiText.downloadsResume,
                                  Icons.play_arrow_rounded,
                                  onResume!,
                                ),
                              if (onRetry != null)
                                _action(
                                  UiText.downloadsRetry,
                                  Icons.refresh_rounded,
                                  onRetry!,
                                ),
                              if (onCancel != null)
                                _action(
                                  UiText.downloadsCancel,
                                  Icons.close_rounded,
                                  onCancel!,
                                ),
                              _action(
                                UiText.downloadsDelete,
                                Icons.delete_outline_rounded,
                                onDelete,
                                danger: true,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action(
    String label,
    IconData icon,
    VoidCallback onPressed, {
    bool danger = false,
  }) {
    final color = danger ? CotasColors.error : Colors.white;
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: danger ? 0.7 : 0.28)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        minimumSize: const Size(0, 40),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }

  String _amount(DownloadRecord record) {
    final done = formatByteSize(record.bytes);
    final total = record.totalBytes;
    final percent = record.progress;
    final amount = UiText.downloadsAmount(
      done,
      total == null ? null : formatByteSize(total),
    );
    if (percent == null) {
      return amount;
    }
    return '${(percent * 100).round()}% · $amount';
  }
}

class _DownloadFiltersSheet extends StatefulWidget {
  const _DownloadFiltersSheet({required this.initial});

  final _DownloadStatus initial;

  @override
  State<_DownloadFiltersSheet> createState() => _DownloadFiltersSheetState();
}

class _DownloadFiltersSheetState extends State<_DownloadFiltersSheet> {
  late _DownloadStatus _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      key: const Key('downloads-filters-sheet'),
      decoration: const BoxDecoration(
        color: CotasColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          UiText.myDevicesFilters,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          UiText.downloadsFiltersSubtitle,
                          style: const TextStyle(
                            color: CotasColors.onSurfaceVariant,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _draft = _DownloadStatus.all),
                    child: Text(UiText.myDevicesFiltersClear),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                decoration: BoxDecoration(
                  color: CotasColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      UiText.myDevicesFilterStatus,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: CotasColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final value in _DownloadStatus.values)
                          ChoiceChip(
                            label: Text(_label(value)),
                            selected: _draft == value,
                            onSelected: (_) => setState(() => _draft = value),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('downloads-filters-apply'),
                onPressed: () => Navigator.pop(context, _draft),
                child: Text(UiText.myDevicesFiltersApply),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _label(_DownloadStatus value) {
    return switch (value) {
      _DownloadStatus.all => UiText.myDevicesFilterAll,
      _DownloadStatus.active => UiText.downloadsFilterActive,
      _DownloadStatus.paused => UiText.downloadsPaused,
      _DownloadStatus.completed => UiText.downloadsFilterCompleted,
      _DownloadStatus.failed => UiText.downloadsFilterFailed,
    };
  }
}
