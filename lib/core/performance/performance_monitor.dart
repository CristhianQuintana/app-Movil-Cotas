/// Ventanas de frames. Una ventana lenta no cambia el perfil.
final class PerformanceMonitor {
  int _frames = 0;
  int _slow = 0;
  int _badWindows = 0;
  int _goodWindows = 0;

  static const slowFrameMs = 32;
  static const minFrames = 20;
  static const badRatio = 0.25;
  static const goodRatio = 0.05;
  static const badWindowsNeeded = 2;
  static const goodWindowsNeeded = 3;

  void addFrame({required int totalMs}) {
    _frames += 1;
    if (totalMs > slowFrameMs) {
      _slow += 1;
    }
  }

  /// -1 degradar, 1 recuperar, 0 esperar.
  int consumeSuggestion() {
    final frames = _frames;
    final slow = _slow;
    _frames = 0;
    _slow = 0;
    if (frames < minFrames) {
      return 0;
    }
    final ratio = slow / frames;
    if (ratio >= badRatio) {
      _badWindows += 1;
      _goodWindows = 0;
      if (_badWindows >= badWindowsNeeded) {
        _badWindows = 0;
        return -1;
      }
      return 0;
    }
    if (ratio <= goodRatio) {
      _goodWindows += 1;
      _badWindows = 0;
      if (_goodWindows >= goodWindowsNeeded) {
        _goodWindows = 0;
        return 1;
      }
      return 0;
    }
    _badWindows = 0;
    _goodWindows = 0;
    return 0;
  }
}
