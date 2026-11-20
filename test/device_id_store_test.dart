import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FixedDeviceIdStore devuelve el id fijo', () async {
    const store = FixedDeviceIdStore('11111111-1111-4111-8111-111111111111');
    expect(await store.getOrCreate(), '11111111-1111-4111-8111-111111111111');
  });
}
