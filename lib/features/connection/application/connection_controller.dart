import 'package:appcotasiptv/features/connection/data/health_api.dart';
import 'package:appcotasiptv/features/connection/domain/backend_connection.dart';
import 'package:flutter/foundation.dart';

final class ConnectionController extends ChangeNotifier {
  ConnectionController(this._health);

  final HealthApi _health;
  ConnectionPhase phase = ConnectionPhase.checking;
  String? correlationId;
  Future<void>? _inFlight;

  /// Reutiliza la comprobación en curso para no devolver antes de tiempo.
  Future<void> check() {
    final existing = _inFlight;
    if (existing != null) {
      return existing;
    }
    final future = _runCheck();
    _inFlight = future;
    return future.whenComplete(() {
      if (identical(_inFlight, future)) {
        _inFlight = null;
      }
    });
  }

  Future<void> _runCheck() async {
    phase = ConnectionPhase.checking;
    correlationId = null;
    notifyListeners();
    try {
      final result = await _health.check();
      phase = result.phase;
      correlationId = result.correlationId;
    } finally {
      notifyListeners();
    }
  }
}
