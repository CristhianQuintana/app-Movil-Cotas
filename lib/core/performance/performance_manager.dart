import 'dart:async';

import 'package:appcotasiptv/core/performance/adaptive_image_manager.dart';
import 'package:appcotasiptv/core/performance/connectivity_performance_service.dart';
import 'package:appcotasiptv/core/performance/device_capability_service.dart';
import 'package:appcotasiptv/core/performance/memory_manager.dart';
import 'package:appcotasiptv/core/performance/performance_config.dart';
import 'package:appcotasiptv/core/performance/performance_monitor.dart';
import 'package:appcotasiptv/core/performance/performance_profile.dart';
import 'package:appcotasiptv/core/performance/platform_performance_adapter.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class PerformancePreferenceStore {
  Future<PerformanceMode> read();
  Future<void> write(PerformanceMode mode);
}

final class MemoryPerformancePreferenceStore
    implements PerformancePreferenceStore {
  PerformanceMode mode = PerformanceMode.automatic;

  @override
  Future<PerformanceMode> read() async => mode;

  @override
  Future<void> write(PerformanceMode value) async {
    mode = value;
  }
}

final class SharedPerformancePreferenceStore
    implements PerformancePreferenceStore {
  static const _key = 'cotas.performance.mode';

  @override
  Future<PerformanceMode> read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return PerformanceMode.parse(prefs.getString(_key));
    } on Object {
      return PerformanceMode.automatic;
    }
  }

  @override
  Future<void> write(PerformanceMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, mode.name);
    } on Object {
      // La preferencia sigue en memoria hasta el próximo arranque.
    }
  }
}

final class PerformanceManager extends ChangeNotifier {
  PerformanceManager({
    DeviceCapabilitySource? source,
    PerformancePreferenceStore? store,
    ConnectivityPerformanceService? connectivity,
    MemoryManager? memory,
    this.enableMonitor = true,
    DateTime Function()? now,
  }) : _source = source ?? AndroidDeviceCapabilityService(),
       _store = store ?? SharedPerformancePreferenceStore(),
       _connectivity = connectivity ?? ConnectivityPerformanceService(),
       _memory = memory ?? MemoryManager(),
       _now = now ?? DateTime.now;

  static const minChangeInterval = Duration(seconds: 20);
  static const probeInterval = Duration(seconds: 30);
  static const sampleInterval = Duration(seconds: 8);

  final DeviceCapabilitySource _source;
  final PerformancePreferenceStore _store;
  final ConnectivityPerformanceService _connectivity;
  final MemoryManager _memory;
  final bool enableMonitor;
  final DateTime Function() _now;
  final PerformanceMonitor _monitor = PerformanceMonitor();

  PerformanceMode mode = PerformanceMode.automatic;
  PerformanceProfile measured = PerformanceProfile.balanced;
  DeviceSnapshot snapshot = DeviceSnapshot.unknown;
  ConnectivityReading network = ConnectivityReading.unknown;

  bool _started = false;
  bool _modeTouched = false;
  int _offset = 0;
  DateTime? _lastChange;
  DateTime? _lastProbe;
  Timer? _sampleTimer;
  bool _listening = false;

  PerformanceProfile get effective {
    if (mode == PerformanceMode.visualHigh) {
      return PerformanceProfile.high;
    }
    if (mode == PerformanceMode.balanced) {
      return PerformanceProfile.balanced;
    }
    if (mode == PerformanceMode.maxPerformance) {
      return PerformanceProfile.low;
    }
    return PerformanceProfile.fromRank(measured.rank + _offset);
  }

  PerformanceConfig get config => PerformanceConfig.of(effective);

  PlaybackTuning get playback => playbackTuning(
    profile: effective,
    device: snapshot,
    network: network,
  );

  int adaptPrefetch(int requested) =>
      AdaptiveImageManager.prefetchLimit(config, requested);

  Future<void> start() async {
    if (_started) {
      return;
    }
    _started = true;
    final saved = await _store.read();
    if (!_modeTouched) {
      mode = saved;
    }
    snapshot = await _source.read();
    network = await _connectivity.measure(transport: snapshot.transport);
    measured = classifyDevice(snapshot);
    _memory.apply(config);
    _attachMonitor();
    notifyListeners();
  }

  Future<void> setMode(PerformanceMode value) async {
    _modeTouched = true;
    mode = value;
    if (value != PerformanceMode.automatic) {
      _offset = 0;
    }
    notifyListeners();
    _memory.apply(config);
    await _store.write(value);
  }

  void onMemoryPressure() {
    _memory.releaseLiveImages();
    if (mode != PerformanceMode.automatic) {
      return;
    }
    _step(-1, force: true);
  }

  Future<void> onResume() async {
    if (!_started) {
      return;
    }
    final clock = _now();
    if (_lastProbe != null && clock.difference(_lastProbe!) < probeInterval) {
      return;
    }
    _lastProbe = clock;
    final runtime = await _source.readRuntime();
    snapshot = _merge(snapshot, runtime);
    network = await _connectivity.measure(transport: snapshot.transport);
    final critical =
        (runtime.thermalStatus != null && runtime.thermalStatus! >= 4) ||
        runtime.lowMemory == true;
    if (critical) {
      _step(-1, force: true);
    }
  }

  /// Aplica la sugerencia del monitor. El modo manual no se pisa.
  void applySuggestion(int delta) {
    if (mode != PerformanceMode.automatic || delta == 0) {
      return;
    }
    _step(delta, force: false);
  }

  void _step(int delta, {required bool force}) {
    final clock = _now();
    if (!force &&
        _lastChange != null &&
        clock.difference(_lastChange!) < minChangeInterval) {
      return;
    }
    final next = (_offset + delta).clamp(-2, 0);
    if (next == _offset) {
      return;
    }
    _offset = next;
    _lastChange = clock;
    _memory.apply(config);
    notifyListeners();
  }

  void _attachMonitor() {
    if (!enableMonitor || _listening) {
      return;
    }
    _listening = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _sampleTimer = Timer.periodic(sampleInterval, (_) {
      applySuggestion(_monitor.consumeSuggestion());
    });
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      _monitor.addFrame(totalMs: timing.totalSpan.inMilliseconds);
    }
  }

  @override
  void dispose() {
    _sampleTimer?.cancel();
    if (_listening) {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    }
    super.dispose();
  }
}

class PerformanceScope extends InheritedNotifier<PerformanceManager> {
  const PerformanceScope({
    super.key,
    required PerformanceManager manager,
    required super.child,
  }) : super(notifier: manager);

  static PerformanceManager? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<PerformanceScope>()
        ?.notifier;
  }

  static PerformanceManager? read(BuildContext context) {
    return context.getInheritedWidgetOfExactType<PerformanceScope>()?.notifier;
  }

  static PlaybackTuning playbackOf(BuildContext context) {
    return read(context)?.playback ?? PlaybackTuning.standard;
  }
}

DeviceSnapshot _merge(DeviceSnapshot base, DeviceSnapshot runtime) {
  return DeviceSnapshot(
    totalRamMb: base.totalRamMb,
    availRamMb: runtime.availRamMb ?? base.availRamMb,
    cpuCores: base.cpuCores,
    sdkInt: base.sdkInt,
    widthPx: base.widthPx,
    heightPx: base.heightPx,
    density: base.density,
    refreshHz: runtime.refreshHz ?? base.refreshHz,
    lowRamDevice: base.lowRamDevice,
    lowMemory: runtime.lowMemory ?? base.lowMemory,
    thermalStatus: runtime.thermalStatus ?? base.thermalStatus,
    freeStorageMb: runtime.freeStorageMb ?? base.freeStorageMb,
    hardwareVideoDecoders: base.hardwareVideoDecoders,
    decodersKnown: base.decodersKnown,
    transport: runtime.transport == NetworkTransport.unknown
        ? base.transport
        : runtime.transport,
  );
}
