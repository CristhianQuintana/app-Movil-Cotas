import 'package:appcotasiptv/core/logging/safe_logger.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_session_store.dart';

void main() {
  test('redacta contraseñas, tokens y URLs de stream', () {
    const raw =
        'password=clave-secreta Authorization: Bearer abc.def-123 accessToken: otro '
        'http://host/live/u/p/1.m3u8 streamUrl=http://host/movie/u/p/2.mp4';

    final clean = redact(raw);

    expect(clean, isNot(contains('clave-secreta')));
    expect(clean, isNot(contains('abc.def-123')));
    expect(clean, isNot(contains('otro')));
    expect(clean, isNot(contains('/live/')));
    expect(clean, contains('[redacted]'));
    expect(clean, contains('[stream-redacted]'));
  });

  test('el texto de la sesión no incluye los tokens', () {
    final session = StoredSession(
      accessToken: 'access-secret',
      refreshToken: 'refresh-secret',
      accessExpiresAt: DateTime.utc(2026, 10, 22),
      tokenType: 'Bearer',
    );

    expect(session.toString(), isNot(contains('access-secret')));
    expect(session.toString(), isNot(contains('refresh-secret')));
  });

  test('una sesión incompleta se descarta', () async {
    final store = MemorySessionStore()..values['access'] = 'solo-access';

    expect(await store.read(), isNull);
    expect(store.values, isEmpty);
  });
}
