import 'package:appcotasiptv/core/performance/performance_profile.dart';

enum NetworkTransport { unknown, none, wifi, cellular, ethernet, other }

/// Lectura de red usada para el búfer. No identifica al usuario.
final class ConnectivityReading {
  const ConnectivityReading({
    this.transport = NetworkTransport.unknown,
    this.online = true,
    this.latencyMs,
  });

  static const unknown = ConnectivityReading();

  final NetworkTransport transport;
  final bool online;
  final int? latencyMs;
}

/// Capacidades medidas. Los campos null significan "no disponible".
final class DeviceSnapshot {
  const DeviceSnapshot({
    this.totalRamMb,
    this.availRamMb,
    this.cpuCores,
    this.sdkInt,
    this.widthPx,
    this.heightPx,
    this.density,
    this.refreshHz,
    this.lowRamDevice,
    this.lowMemory,
    this.thermalStatus,
    this.freeStorageMb,
    this.hardwareVideoDecoders = const [],
    this.decodersKnown = false,
    this.transport = NetworkTransport.unknown,
  });

  static const unknown = DeviceSnapshot();

  final int? totalRamMb;
  final int? availRamMb;
  final int? cpuCores;
  final int? sdkInt;
  final int? widthPx;
  final int? heightPx;
  final double? density;
  final double? refreshHz;
  final bool? lowRamDevice;
  final bool? lowMemory;

  /// PowerManager: 0 none, 3 serious, 4 severe, 5 critical, 6 emergency.
  final int? thermalStatus;
  final int? freeStorageMb;
  final List<String> hardwareVideoDecoders;
  final bool decodersKnown;
  final NetworkTransport transport;

  static DeviceSnapshot fromMap(Map<Object?, Object?> raw) {
    return DeviceSnapshot(
      totalRamMb: _positive(raw['totalRamMb']),
      availRamMb: _nonNegative(raw['availRamMb']),
      cpuCores: _positive(raw['cpuCores']),
      sdkInt: _positive(raw['sdkInt']),
      widthPx: _positive(raw['widthPx']),
      heightPx: _positive(raw['heightPx']),
      density: _positiveDouble(raw['density']),
      refreshHz: _positiveDouble(raw['refreshHz']),
      lowRamDevice: raw['lowRamDevice'] is bool
          ? raw['lowRamDevice'] as bool
          : null,
      lowMemory: raw['lowMemory'] is bool ? raw['lowMemory'] as bool : null,
      thermalStatus: _nonNegative(raw['thermalStatus']),
      freeStorageMb: _nonNegative(raw['freeStorageMb']),
      hardwareVideoDecoders: _strings(raw['videoDecoders']),
      decodersKnown: raw['decodersKnown'] == true,
      transport: _transport(raw['networkTransport']),
    );
  }
}

abstract class DeviceCapabilitySource {
  Future<DeviceSnapshot> read();

  /// RAM, temperatura y red. No vuelve a enumerar códecs.
  Future<DeviceSnapshot> readRuntime();
}

final class FixedCapabilitySource implements DeviceCapabilitySource {
  const FixedCapabilitySource(this.snapshot, {this.runtime});

  final DeviceSnapshot snapshot;
  final DeviceSnapshot? runtime;

  @override
  Future<DeviceSnapshot> read() async => snapshot;

  @override
  Future<DeviceSnapshot> readRuntime() async => runtime ?? snapshot;
}

int knownCapabilitySignals(DeviceSnapshot device) {
  var known = 0;
  if (device.lowRamDevice != null) known += 1;
  if (device.totalRamMb != null) known += 1;
  if (device.availRamMb != null) known += 1;
  if (device.cpuCores != null) known += 1;
  if (device.sdkInt != null) known += 1;
  if (device.widthPx != null && device.heightPx != null) known += 1;
  if (device.refreshHz != null) known += 1;
  if (device.thermalStatus != null) known += 1;
  if (device.lowMemory != null) known += 1;
  if (device.decodersKnown) known += 1;
  if (device.freeStorageMb != null) known += 1;
  return known;
}

/// Varias señales. Con menos de tres datos conocidos se queda en equilibrado.
PerformanceProfile classifyDevice(DeviceSnapshot device) {
  if (knownCapabilitySignals(device) < 3) {
    return PerformanceProfile.balanced;
  }
  var score = 0;
  if (device.lowRamDevice == true) {
    score -= 3;
  }
  final ram = device.totalRamMb;
  if (ram != null) {
    if (ram < 2800) {
      score -= 2;
    } else if (ram < 4500) {
      score -= 1;
    } else if (ram >= 7500) {
      score += 2;
    } else if (ram >= 5500) {
      score += 1;
    }
  }
  final avail = device.availRamMb;
  if (avail != null) {
    if (avail < 600) {
      score -= 2;
    } else if (avail < 1200) {
      score -= 1;
    } else if (avail >= 2200) {
      score += 1;
    }
  }
  final cores = device.cpuCores;
  if (cores != null) {
    if (cores <= 4) {
      score -= 1;
    } else if (cores >= 8) {
      score += 1;
    }
  }
  final sdk = device.sdkInt;
  if (sdk != null) {
    if (sdk < 28) {
      score -= 1;
    } else if (sdk >= 33) {
      score += 1;
    }
  }
  final width = device.widthPx;
  final height = device.heightPx;
  if (width != null && height != null && ram != null && ram < 6000) {
    if (width * height >= 2400 * 1080) {
      score -= 1;
    }
  }
  final refresh = device.refreshHz;
  if (refresh != null && ram != null && ram < 6000 && refresh >= 90) {
    score -= 1;
  }
  final thermal = device.thermalStatus;
  if (thermal != null) {
    if (thermal >= 4) {
      score -= 2;
    } else if (thermal >= 3) {
      score -= 1;
    }
  }
  if (device.lowMemory == true) {
    score -= 2;
  }
  if (device.decodersKnown) {
    final hardware = device.hardwareVideoDecoders.any(
      (mime) =>
          mime.contains('avc') || mime.contains('hevc') || mime.contains('vp9'),
    );
    score += hardware ? 1 : -1;
  }
  final storage = device.freeStorageMb;
  if (storage != null && storage < 512) {
    score -= 1;
  }
  if (score <= -3) {
    return PerformanceProfile.low;
  }
  if (score >= 3) {
    return PerformanceProfile.high;
  }
  return PerformanceProfile.balanced;
}

int? _positive(Object? value) {
  final number = _nonNegative(value);
  if (number == null || number <= 0) {
    return null;
  }
  return number;
}

int? _nonNegative(Object? value) {
  if (value is int && value >= 0) {
    return value;
  }
  if (value is num && value >= 0) {
    return value.round();
  }
  return null;
}

double? _positiveDouble(Object? value) {
  if (value is num && value > 0) {
    return value.toDouble();
  }
  return null;
}

List<String> _strings(Object? value) {
  if (value is! List) {
    return const [];
  }
  return [for (final item in value) if (item is String && item.isNotEmpty) item];
}

NetworkTransport _transport(Object? value) {
  return switch (value) {
    'none' => NetworkTransport.none,
    'wifi' => NetworkTransport.wifi,
    'cellular' => NetworkTransport.cellular,
    'ethernet' => NetworkTransport.ethernet,
    'other' => NetworkTransport.other,
    _ => NetworkTransport.unknown,
  };
}
