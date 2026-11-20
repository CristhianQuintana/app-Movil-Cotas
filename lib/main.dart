import 'package:appcotasiptv/app/app_dependencies.dart';
import 'package:appcotasiptv/app/cotas_app.dart';
import 'package:appcotasiptv/core/config/app_config.dart';
import 'package:appcotasiptv/core/diagnostics/startup_clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  StartupClock.watch.start();
  WidgetsFlutterBinding.ensureInitialized();
  StartupClock.mark('flutter-ready');
  // Barra de navegación del sistema (home/ventanas/atrás) en negro.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.black,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarDividerColor: Colors.black,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  // Barras del sistema visibles con color sólido (evita franja blanca en gesture/nav).
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.manual,
    overlays: SystemUiOverlay.values,
  );
  // Limita bitmaps en memoria (onboarding PNG + pósters) para evitar OOM al entrar.
  PaintingBinding.instance.imageCache.maximumSize = 80;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 48 << 20;
  try {
    final config = AppConfig.resolve();
    runApp(CotasApp(dependencies: AppDependencies.production(config)));
  } on AppConfigException catch (error) {
    runApp(CotasConfigErrorApp(message: error.message));
  }
}
