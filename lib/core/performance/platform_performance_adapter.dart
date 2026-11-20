import 'package:appcotasiptv/core/performance/device_capability_service.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';

/// Lee Android una vez al arranque. Si el canal no existe, completa con
/// device_info_plus y deja en null lo que no se pueda saber.
final class AndroidDeviceCapabilityService implements DeviceCapabilitySource {
  AndroidDeviceCapabilityService({
    DeviceInfoPlugin? deviceInfo,
    MethodChannel? channel,
  }) : _deviceInfo = deviceInfo ?? DeviceInfoPlugin(),
       _channel = channel ?? const MethodChannel(_channelName);

  static const _channelName = 'com.cotasperu.iptv/performance';

  final DeviceInfoPlugin _deviceInfo;
  final MethodChannel _channel;

  @override
  Future<DeviceSnapshot> read() => _read('snapshot', fillGaps: true);

  @override
  Future<DeviceSnapshot> readRuntime() => _read('runtime', fillGaps: false);

  Future<DeviceSnapshot> _read(String method, {required bool fillGaps}) async {
    var snapshot = DeviceSnapshot.unknown;
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(method);
      if (raw != null) {
        snapshot = DeviceSnapshot.fromMap(raw);
      }
    } on Object {
      snapshot = DeviceSnapshot.unknown;
    }
    if (fillGaps && knownCapabilitySignals(snapshot) < 3) {
      snapshot = await _fill(snapshot);
    }
    return snapshot;
  }

  Future<DeviceSnapshot> _fill(DeviceSnapshot native) async {
    try {
      final info = await _deviceInfo.deviceInfo;
      if (info is! AndroidDeviceInfo) {
        return native;
      }
      final ram = info.physicalRamSize > 0 ? info.physicalRamSize : null;
      return DeviceSnapshot(
        totalRamMb: native.totalRamMb ?? ram,
        availRamMb: native.availRamMb,
        cpuCores: native.cpuCores,
        sdkInt: native.sdkInt ?? info.version.sdkInt,
        widthPx: native.widthPx,
        heightPx: native.heightPx,
        density: native.density,
        refreshHz: native.refreshHz,
        lowRamDevice: native.lowRamDevice,
        lowMemory: native.lowMemory ?? info.isLowRamDevice,
        thermalStatus: native.thermalStatus,
        freeStorageMb: native.freeStorageMb,
        hardwareVideoDecoders: native.hardwareVideoDecoders,
        decodersKnown: native.decodersKnown,
        transport: native.transport,
      );
    } on Object {
      return native;
    }
  }
}
