import 'package:flutter/foundation.dart';

/// Marcas de arranque. No incluyen datos del usuario.
abstract final class StartupClock {
  static final Stopwatch watch = Stopwatch();

  static void mark(String event) {
    debugPrint('cotas startup $event ${watch.elapsedMilliseconds}ms');
  }
}
