import 'dart:math';

import 'package:appcotasiptv/core/security/cotas_secure_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Identificador estable del dispositivo para `LoginRequestDto.deviceId`.
abstract class DeviceIdStore {
  Future<String> getOrCreate();
}

final class SecureDeviceIdStore implements DeviceIdStore {
  SecureDeviceIdStore({FlutterSecureStorage? storage, Random? random})
    : _storage = storage ?? CotasSecureStorage.instance,
      _random = random ?? Random.secure();

  static const _key = 'device_id';

  /// UUID v4: el DTO público exige `matches` (formato UUID).
  static final _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );

  final FlutterSecureStorage _storage;
  final Random _random;

  @override
  Future<String> getOrCreate() async {
    final existing = await _storage.read(key: _key);
    if (existing != null && _uuidPattern.hasMatch(existing)) {
      return existing;
    }
    final created = _newUuidV4();
    await _storage.write(key: _key, value: created);
    return created;
  }

  String _newUuidV4() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int value) => value.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-'
        '${h.substring(8, 12)}-'
        '${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-'
        '${h.substring(20)}';
  }
}

final class FixedDeviceIdStore implements DeviceIdStore {
  const FixedDeviceIdStore(this.id);

  final String id;

  @override
  Future<String> getOrCreate() async => id;
}
