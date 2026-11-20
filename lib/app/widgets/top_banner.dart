import 'dart:async';

import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:flutter/material.dart';

enum TopBannerKind { success, info, error }

/// Mensaje flotante arriba (no SnackBar inferior).
void showTopBanner(
  BuildContext context, {
  required String message,
  TopBannerKind kind = TopBannerKind.success,
  Duration duration = const Duration(seconds: 5),
}) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) {
    return;
  }
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _TopBannerOverlay(
      message: message,
      kind: kind,
      duration: duration,
      onDone: () {
        entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _TopBannerOverlay extends StatefulWidget {
  const _TopBannerOverlay({
    required this.message,
    required this.kind,
    required this.duration,
    required this.onDone,
  });

  final String message;
  final TopBannerKind kind;
  final Duration duration;
  final VoidCallback onDone;

  @override
  State<_TopBannerOverlay> createState() => _TopBannerOverlayState();
}

class _TopBannerOverlayState extends State<_TopBannerOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
    _timer = Timer(widget.duration, _dismiss);
  }

  Future<void> _dismiss() async {
    if (!mounted) {
      return;
    }
    await _controller.reverse();
    if (mounted) {
      widget.onDone();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Color get _bg {
    switch (widget.kind) {
      case TopBannerKind.success:
        return const Color(0xFF0F3D2E);
      case TopBannerKind.info:
        return const Color(0xFF0D2A4A);
      case TopBannerKind.error:
        return const Color(0xFF4A1515);
    }
  }

  Color get _accent {
    switch (widget.kind) {
      case TopBannerKind.success:
        return const Color(0xFF3DFF8A);
      case TopBannerKind.info:
        return CotasColors.brandBlueBright;
      case TopBannerKind.error:
        return CotasColors.error;
    }
  }

  IconData get _icon {
    switch (widget.kind) {
      case TopBannerKind.success:
        return Icons.check_circle_rounded;
      case TopBannerKind.info:
        return Icons.info_rounded;
      case TopBannerKind.error:
        return Icons.error_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SlideTransition(
        position: _slide,
        child: FadeTransition(
          opacity: _fade,
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, top + 8, 12, 0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _accent.withValues(alpha: 0.55)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                  child: Row(
                    children: [
                      Icon(_icon, color: _accent, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.message,
                          style: TextStyle(
                            color: _accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            height: 1.25,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _dismiss,
                        icon: Icon(Icons.close_rounded, color: _accent),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
