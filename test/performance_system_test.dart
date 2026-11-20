import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/network/network_probe.dart';
import 'package:appcotasiptv/core/performance/adaptive_image_manager.dart';
import 'package:appcotasiptv/core/performance/connectivity_performance_service.dart';
import 'package:appcotasiptv/core/performance/device_capability_service.dart';
import 'package:appcotasiptv/core/performance/performance_config.dart';
import 'package:appcotasiptv/core/performance/performance_manager.dart';
import 'package:appcotasiptv/core/performance/performance_monitor.dart';
import 'package:appcotasiptv/core/performance/performance_profile.dart';
import 'package:appcotasiptv/features/account/presentation/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/fakes.dart';

const _low = DeviceSnapshot(
  totalRamMb: 2048,
  availRamMb: 400,
  cpuCores: 4,
  sdkInt: 26,
  lowRamDevice: true,
  decodersKnown: true,
  hardwareVideoDecoders: ['video/avc'],
);

const _high = DeviceSnapshot(
  totalRamMb: 8192,
  availRamMb: 3000,
  cpuCores: 8,
  sdkInt: 34,
  widthPx: 1080,
  heightPx: 2400,
  refreshHz: 120,
  lowRamDevice: false,
  lowMemory: false,
  thermalStatus: 0,
  freeStorageMb: 20000,
  decodersKnown: true,
  hardwareVideoDecoders: ['video/avc', 'video/hevc'],
);

PerformanceManager _manager(
  DeviceSnapshot snapshot, {
  DateTime Function()? now,
  PerformancePreferenceStore? store,
}) {
  return PerformanceManager(
    source: FixedCapabilitySource(snapshot),
    store: store ?? MemoryPerformancePreferenceStore(),
    connectivity: ConnectivityPerformanceService(
      probe: const FixedNetworkProbe(true),
    ),
    enableMonitor: false,
    now: now,
  );
}

void main() {
  test('un solo dato no clasifica el teléfono', () {
    expect(
      classifyDevice(const DeviceSnapshot(totalRamMb: 8192)),
      PerformanceProfile.balanced,
    );
    expect(
      classifyDevice(const DeviceSnapshot(cpuCores: 8)),
      PerformanceProfile.balanced,
    );
  });

  test('varias señales débiles eligen LOW y las holgadas HIGH', () {
    expect(classifyDevice(_low), PerformanceProfile.low);
    expect(classifyDevice(_high), PerformanceProfile.high);
    expect(
      classifyDevice(
        const DeviceSnapshot(
          totalRamMb: 4096,
          cpuCores: 6,
          sdkInt: 30,
          lowRamDevice: false,
          decodersKnown: true,
          hardwareVideoDecoders: ['video/avc'],
        ),
      ),
      PerformanceProfile.balanced,
    );
  });

  test('los tres perfiles conservan las mismas funciones', () {
    for (final profile in PerformanceProfile.values) {
      final config = PerformanceConfig.of(profile);
      expect(config.keepsAllFeatures, isTrue);
      expect(config.profile, profile);
    }
    expect(performanceFeatures, containsAll(['login', 'xtream', 'player', 'downloads']));
  });

  test('la imagen se ajusta al tamaño y no se estira a 4K', () {
    final wide = AdaptiveImageManager.decodeWidth(
      logicalWidth: 360,
      devicePixelRatio: 3,
      config: PerformanceConfig.high,
    );
    final light = AdaptiveImageManager.decodeWidth(
      logicalWidth: 360,
      devicePixelRatio: 3,
      config: PerformanceConfig.low,
    );
    expect(wide, 720);
    expect(light, lessThan(wide));
    expect(light, greaterThanOrEqualTo(72));
    expect(
      AdaptiveImageManager.prefetchLimit(PerformanceConfig.low, 36),
      lessThan(36),
    );
    expect(
      AdaptiveImageManager.prefetchLimit(PerformanceConfig.high, 36),
      36,
    );
  });

  test('el reproductor no fuerza una resolución', () {
    final high = playbackTuning(
      profile: PerformanceProfile.high,
      device: _high,
      network: ConnectivityReading.unknown,
    );
    final low = playbackTuning(
      profile: PerformanceProfile.low,
      device: _low,
      network: const ConnectivityReading(online: true, latencyMs: 40),
    );
    final slow = playbackTuning(
      profile: PerformanceProfile.low,
      device: _low,
      network: const ConnectivityReading(online: true, latencyMs: 1200),
    );
    expect(high.bufferBytes, 32 * 1024 * 1024);
    expect(high.forcedHeight, isNull);
    expect(high.preferHardwareDecoder, isTrue);
    expect(low.bufferBytes, 12 * 1024 * 1024);
    expect(low.forcedHeight, isNull);
    expect(slow.bufferBytes, 16 * 1024 * 1024);
    expect(slow.qualityNote, singleVariantNote);
  });

  test('una ventana lenta no baja el perfil; dos seguidas sí', () async {
    var clock = DateTime.utc(2026, 1, 1);
    final manager = _manager(_high, now: () => clock);
    await manager.start();
    expect(manager.effective, PerformanceProfile.high);
    final monitor = PerformanceMonitor();
    for (var i = 0; i < 20; i++) {
      monitor.addFrame(totalMs: 50);
    }
    expect(monitor.consumeSuggestion(), 0);
    for (var i = 0; i < 20; i++) {
      monitor.addFrame(totalMs: 50);
    }
    manager.applySuggestion(monitor.consumeSuggestion());
    expect(manager.effective, PerformanceProfile.balanced);
    clock = clock.add(const Duration(seconds: 1));
    manager.applySuggestion(-1);
    expect(manager.effective, PerformanceProfile.balanced);
    clock = clock.add(const Duration(seconds: 21));
    manager.applySuggestion(-1);
    expect(manager.effective, PerformanceProfile.low);
    manager.dispose();
  });

  test('el modo manual no lo pisa la monitorización', () async {
    final store = MemoryPerformancePreferenceStore();
    final manager = _manager(_high, store: store);
    await manager.start();
    await manager.setMode(PerformanceMode.maxPerformance);
    manager.applySuggestion(-1);
    manager.onMemoryPressure();
    expect(manager.mode, PerformanceMode.maxPerformance);
    expect(manager.effective, PerformanceProfile.low);
    expect(store.mode, PerformanceMode.maxPerformance);
    final restored = _manager(_high, store: store);
    await restored.start();
    expect(restored.mode, PerformanceMode.maxPerformance);
    expect(restored.effective, PerformanceProfile.low);
    restored.dispose();
    manager.dispose();
  });

  test('la presión de memoria baja solo el modo automático', () async {
    final manager = _manager(_high);
    await manager.start();
    manager.onMemoryPressure();
    expect(manager.effective, PerformanceProfile.balanced);
    expect(manager.mode, PerformanceMode.automatic);
    manager.dispose();
  });

  testWidgets('ajustes guarda máximo rendimiento', (tester) async {
    final client = http.Client();
    final dependencies = testDependencies(client: client);
    addTearDown(() {
      dependencies.dispose();
      client.close();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(
          preferences: dependencies.preferencesController,
          performance: dependencies.performance,
        ),
      ),
    );
    expect(find.text(UiText.settingsPerformance), findsOneWidget);
    expect(find.text('Apariencia'), findsNothing);
    await tester.tap(find.byKey(const Key('settings-performance-max')));
    await tester.pump();
    expect(dependencies.performance.mode, PerformanceMode.maxPerformance);
    expect(find.text(UiText.settingsPerformanceNowLight), findsOneWidget);
  });
}
