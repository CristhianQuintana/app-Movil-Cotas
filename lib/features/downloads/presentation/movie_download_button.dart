import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/downloads/application/download_controller.dart';
import 'package:appcotasiptv/features/downloads/domain/download_models.dart';
import 'package:flutter/material.dart';

class MovieDownloadButton extends StatefulWidget {
  const MovieDownloadButton({
    super.key,
    required this.downloads,
    required this.accountUserId,
    required this.mode,
    required this.contentId,
    required this.title,
    required this.extension,
    required this.resolve,
    this.posterUrl,
    this.backdropUrl,
  });

  final DownloadController downloads;
  final String accountUserId;
  final String mode;
  final String contentId;
  final String title;
  final String extension;
  final Future<DownloadTarget?> Function() resolve;
  final String? posterUrl;
  final String? backdropUrl;

  @override
  State<MovieDownloadButton> createState() => _MovieDownloadButtonState();
}

class _MovieDownloadButtonState extends State<MovieDownloadButton> {
  /// Verdadero solo si la descarga se inició en esta visita a la ficha.
  bool _armed = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.downloads,
      builder: (context, _) {
        final record = widget.downloads.find(
          accountUserId: widget.accountUserId,
          mode: widget.mode,
          contentId: widget.contentId,
        );
        final phase = record?.phase;
        final Widget control;
        if (phase == DownloadPhase.running || phase == DownloadPhase.pending) {
          control = Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Colors.white,
                value: record?.progress,
              ),
            ),
          );
        } else if (phase == DownloadPhase.completed && _armed) {
          control = const Icon(
            Icons.check_rounded,
            color: Colors.white,
            size: 28,
          );
        } else if (phase == DownloadPhase.completed) {
          control = const SizedBox.shrink();
        } else if (phase == DownloadPhase.paused && record != null) {
          control = OutlinedButton.icon(
            onPressed: () => widget.downloads.resume(record),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(UiText.downloadsResume),
          );
        } else if (phase == DownloadPhase.failed && record != null) {
          control = OutlinedButton.icon(
            onPressed: () => widget.downloads.retry(record),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(UiText.downloadsRetry),
          );
        } else {
          control = OutlinedButton.icon(
            key: Key('download-${widget.contentId}'),
            onPressed: () {
              setState(() => _armed = true);
              widget.downloads.start(
                accountUserId: widget.accountUserId,
                mode: widget.mode,
                contentId: widget.contentId,
                title: widget.title,
                extension: widget.extension,
                resolve: widget.resolve,
                posterUrl: widget.posterUrl,
                backdropUrl: widget.backdropUrl,
              );
            },
            icon: const Icon(Icons.download_rounded),
            label: Text(UiText.downloadsAction),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            control,
            if (widget.downloads.message != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  widget.downloads.message!,
                  style: const TextStyle(color: Color(0xFFFF8A80)),
                ),
              ),
          ],
        );
      },
    );
  }
}
