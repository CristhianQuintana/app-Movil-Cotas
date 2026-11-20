import 'package:appcotasiptv/features/onboarding/domain/onboarding_constants.dart';
import 'package:flutter/material.dart';

/// Apertura con el logo COTAS TV sobre negro. El fondo del login se decodifica
/// mientras el logo está en pantalla, así al cerrar el degradado ya está listo.
class BrandIntroOverlay extends StatefulWidget {
  const BrandIntroOverlay({
    super.key,
    required this.onFinished,
    this.shellReady,
  });

  final VoidCallback onFinished;

  /// La pantalla de destino ya está montada debajo del logo.
  final Future<void>? shellReady;

  /// Tiempo mínimo con el logo en pantalla antes del cierre.
  static const minimumOnScreen = Duration(seconds: 5);

  @override
  State<BrandIntroOverlay> createState() => _BrandIntroOverlayState();
}

class _BrandIntroOverlayState extends State<BrandIntroOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _enter;
  late final AnimationController _exit;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _exit = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _play());
  }

  Future<void> _play() async {
    final warm = _warmLogin();
    final hold = Future<void>.delayed(BrandIntroOverlay.minimumOnScreen);
    await _enter.forward();
    if (!mounted) {
      return;
    }
    await Future.wait<void>([
      warm,
      hold,
      if (widget.shellReady != null) widget.shellReady!,
    ]);
    if (!mounted) {
      return;
    }
    setState(() => _closing = true);
    await _exit.forward();
    if (!mounted) {
      return;
    }
    widget.onFinished();
  }

  Future<void> _warmLogin() async {
    try {
      await Future.wait([
        precacheImage(const AssetImage(OnboardingAssets.logo), context),
        precacheImage(
          const AssetImage(OnboardingAssets.loginBackdrop),
          context,
        ),
        precacheImage(const AssetImage(OnboardingAssets.googleMark), context),
      ]).timeout(const Duration(seconds: 3));
    } on Object {
      // Si una imagen tarda, el cierre sigue y el login usa el fondo negro.
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_enter, _exit]),
      builder: (context, _) {
        final enter = Curves.easeOutCubic.transform(_enter.value);
        final exit = Curves.easeInCubic.transform(_exit.value);
        final logo = (_closing ? 1 - exit : enter).clamp(0.0, 1.0);
        final veil = (_closing ? exit : 1 - enter).clamp(0.0, 1.0);
        final layer = _closing ? (1 - exit) : 1.0;
        final width = MediaQuery.sizeOf(context).width * 0.72;
        return IgnorePointer(
          child: Opacity(
            opacity: layer.clamp(0.0, 1.0),
            child: ColoredBox(
              color: Colors.black,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Center(
                    child: Opacity(
                      opacity: logo,
                      child: Transform.scale(
                        scale: 0.94 + (0.06 * logo),
                        child: Image.asset(
                          OnboardingAssets.logo,
                          width: width,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: veil),
                          Colors.black.withValues(alpha: veil * 0.2),
                          Colors.black.withValues(alpha: veil),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
