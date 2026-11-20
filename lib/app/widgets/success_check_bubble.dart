import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:flutter/material.dart';

/// Burbuja naranja compacta con check animado (sin texto).
void showSuccessCheckBubble(BuildContext context) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) {
    return;
  }
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _SuccessCheckBubble(
      onDone: () {
        entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _SuccessCheckBubble extends StatefulWidget {
  const _SuccessCheckBubble({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_SuccessCheckBubble> createState() => _SuccessCheckBubbleState();
}

class _SuccessCheckBubbleState extends State<_SuccessCheckBubble>
    with TickerProviderStateMixin {
  late final AnimationController _enter;
  late final AnimationController _check;
  late final AnimationController _exit;
  late final Animation<double> _enterScale;
  late final Animation<double> _enterFade;
  late final Animation<double> _exitScale;
  late final Animation<double> _exitFade;

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _check = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _exit = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _enterScale = CurvedAnimation(parent: _enter, curve: Curves.easeOutBack);
    _enterFade = CurvedAnimation(parent: _enter, curve: Curves.easeOut);
    _exitScale = Tween<double>(begin: 1, end: 0.72).animate(
      CurvedAnimation(parent: _exit, curve: Curves.easeInCubic),
    );
    _exitFade = CurvedAnimation(parent: _exit, curve: Curves.easeIn);
    _run();
  }

  Future<void> _run() async {
    await _enter.forward();
    if (!mounted) {
      return;
    }
    await _check.forward();
    if (!mounted) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 520));
    if (!mounted) {
      return;
    }
    await _exit.forward();
    if (mounted) {
      widget.onDone();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _check.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: Listenable.merge([_enter, _check, _exit]),
        builder: (context, child) {
          final scale = _exit.isAnimating || _exit.isCompleted
              ? _exitScale.value
              : _enterScale.value;
          final opacity = _exit.isAnimating || _exit.isCompleted
              ? (1 - _exitFade.value)
              : _enterFade.value;
          return Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          );
        },
        child: Align(
          alignment: const Alignment(0, 0.12),
          child: Material(
            color: Colors.transparent,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  colors: [
                    Color(0xFFFF8A2A),
                    CotasColors.secondary,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: CotasColors.secondary.withValues(alpha: 0.45),
                    blurRadius: 28,
                    spreadRadius: 2,
                    offset: const Offset(0, 10),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: SizedBox(
                width: 78,
                height: 78,
                child: Center(
                  child: AnimatedBuilder(
                    animation: _check,
                    builder: (context, _) {
                      return CustomPaint(
                        size: const Size(36, 36),
                        painter: _CheckPainter(
                          progress: Curves.easeOutCubic.transform(
                            _check.value,
                          ),
                        ),
                      );
                    },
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

class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) {
      return;
    }
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.52)
      ..lineTo(size.width * 0.42, size.height * 0.74)
      ..lineTo(size.width * 0.84, size.height * 0.28);

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) {
      return;
    }
    final metric = metrics.first;
    final extract = metric.extractPath(
      0,
      metric.length * progress.clamp(0.0, 1.0),
    );
    canvas.drawPath(extract, paint);

    if (progress > 0.85) {
      final glow = Paint()
        ..color = Colors.white.withValues(
          alpha: 0.22 * ((progress - 0.85) / 0.15).clamp(0.0, 1.0),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(extract, glow);
    }
  }

  @override
  bool shouldRepaint(covariant _CheckPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
