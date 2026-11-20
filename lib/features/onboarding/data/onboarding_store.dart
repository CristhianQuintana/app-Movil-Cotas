import 'package:appcotasiptv/core/security/cotas_secure_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persistencia del onboarding. No guarda contraseñas.
abstract class OnboardingStore {
  Future<bool> isCompleted();
  Future<void> markCompleted();
  Future<void> clearCompleted();
  Future<String?> readContactPhone();
  Future<void> writeContactPhone(String? phone);
  Future<void> writeTermsAcceptance({
    required String version,
    required DateTime acceptedAt,
  });
  Future<String?> readTermsVersion();
  Future<DateTime?> readTermsAcceptedAt();
}

final class SecureOnboardingStore implements OnboardingStore {
  SecureOnboardingStore({FlutterSecureStorage? storage})
    : _storage = storage ?? CotasSecureStorage.instance;

  final FlutterSecureStorage _storage;

  static const _completed = 'cotas.iptv.onboarding.completed';
  static const _phone = 'cotas.iptv.onboarding.contactPhone';
  static const _termsVersion = 'cotas.iptv.onboarding.termsVersion';
  static const _termsAt = 'cotas.iptv.onboarding.termsAcceptedAt';

  @override
  Future<bool> isCompleted() async {
    final value = await _storage.read(key: _completed);
    return value == '1';
  }

  @override
  Future<void> markCompleted() async {
    await _storage.write(key: _completed, value: '1');
  }

  @override
  Future<void> clearCompleted() async {
    await _storage.delete(key: _completed);
  }

  @override
  Future<String?> readContactPhone() => _storage.read(key: _phone);

  @override
  Future<void> writeContactPhone(String? phone) async {
    final trimmed = phone?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await _storage.delete(key: _phone);
      return;
    }
    await _storage.write(key: _phone, value: trimmed);
  }

  @override
  Future<void> writeTermsAcceptance({
    required String version,
    required DateTime acceptedAt,
  }) async {
    await _storage.write(key: _termsVersion, value: version);
    await _storage.write(
      key: _termsAt,
      value: acceptedAt.toUtc().toIso8601String(),
    );
  }

  @override
  Future<String?> readTermsVersion() => _storage.read(key: _termsVersion);

  @override
  Future<DateTime?> readTermsAcceptedAt() async {
    final raw = await _storage.read(key: _termsAt);
    return DateTime.tryParse(raw ?? '')?.toUtc();
  }
}

final class MemoryOnboardingStore implements OnboardingStore {
  MemoryOnboardingStore({bool completed = false}) : _completed = completed;

  bool _completed;
  String? _phone;
  String? _termsVersion;
  DateTime? _termsAt;

  @override
  Future<bool> isCompleted() async => _completed;

  @override
  Future<void> markCompleted() async => _completed = true;

  @override
  Future<void> clearCompleted() async => _completed = false;

  @override
  Future<String?> readContactPhone() async => _phone;

  @override
  Future<void> writeContactPhone(String? phone) async {
    final trimmed = phone?.trim();
    _phone = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  @override
  Future<void> writeTermsAcceptance({
    required String version,
    required DateTime acceptedAt,
  }) async {
    _termsVersion = version;
    _termsAt = acceptedAt.toUtc();
  }

  @override
  Future<String?> readTermsVersion() async => _termsVersion;

  @override
  Future<DateTime?> readTermsAcceptedAt() async => _termsAt;
}
