import 'package:appcotasiptv/core/security/stored_session.dart';

/// Sesión de la línea XUI, independiente de la cuenta COTAS.
abstract class LineSessionPort {
  bool active = false;
  String? accountUserId;

  Future<StoredSession?> read();

  Future<void> writeSession(StoredSession session);

  Future<void> clear();
}

/// Puerto inactivo. Los tests de cuenta no arrastran una línea IPTV.
final class InactiveLineSession implements LineSessionPort {
  @override
  bool active = false;

  @override
  String? accountUserId;

  @override
  Future<void> clear() async {}

  @override
  Future<StoredSession?> read() async => null;

  @override
  Future<void> writeSession(StoredSession session) async {}
}
