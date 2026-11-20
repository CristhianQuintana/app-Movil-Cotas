import 'package:appcotasiptv/features/account/domain/account_subscription.dart';
import 'package:appcotasiptv/features/account/domain/device_quota.dart';

final class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.role,
    required this.mfaEnabled,
    this.fullName,
    this.planName,
    this.accountStatus,
    this.expiresAt,
    this.maxDevices,
    this.connectedSessions,
    this.lastVerifiedAt,
    this.subscriptionSource,
    this.email,
    this.photoUrl,
  });

  final String id;
  final String username;
  final String role;
  final bool mfaEnabled;

  /// Nombre visible COTAS (`displayName` / XUI).
  final String? fullName;

  /// Plan/paquete (legacy; el perfil nuevo no lo muestra).
  final String? planName;

  /// ACTIVE | Active | SUSPENDED | EXPIRED, etc.
  final String? accountStatus;

  /// Vencimiento de la línea (`expiresAt`).
  final DateTime? expiresAt;

  /// Máximo de dispositivos con sesión iniciada (`maxDevices` en `/auth/me`).
  final int? maxDevices;

  /// Dispositivos con sesión activa (`connectedSessions` / `activeDevices`).
  final int? connectedSessions;

  final DateTime? lastVerifiedAt;

  /// `live` | `cache` según `/account/subscription`.
  final String? subscriptionSource;

  /// Correo de la cuenta COTAS, cuando el acceso fue por email o Google.
  final String? email;

  /// Foto de perfil del correo, si el proveedor la entrega.
  final String? photoUrl;

  String get roleLabel {
    switch (role) {
      case 'CUSTOMER':
        return 'Cliente';
      case 'OPERATOR':
        return 'Operador';
      case 'ADMIN':
        return 'Administrador';
      default:
        return 'Cuenta';
    }
  }

  String get accountStatusLabel {
    switch ((accountStatus ?? '').toUpperCase()) {
      case 'ACTIVE':
      case 'ACTIVO':
        return 'Activo';
      case 'SUSPENDED':
      case 'SUSPENDIDO':
        return 'Suspendido';
      case 'EXPIRED':
      case 'VENCIDO':
        return 'Vencido';
      default:
        return accountStatus?.trim().isNotEmpty == true
            ? accountStatus!
            : 'No disponible';
    }
  }

  String get subscriptionSourceLabel {
    switch ((subscriptionSource ?? '').toLowerCase()) {
      case 'live':
        return 'Actualizado';
      case 'cache':
        return 'Guardado';
      default:
        return 'No disponible';
    }
  }

  /// Ej. `1 / 3` (dispositivos con sesión / máximo permitido).
  String get connectionsUsageLabel {
    final active = connectedSessions;
    final max = maxDevices;
    if (active == null && max == null) {
      return 'No disponible';
    }
    if (active != null && max != null) {
      return '$active / $max';
    }
    if (active != null) {
      return '$active / —';
    }
    return '— / $max';
  }

  bool get hasConnectionQuota => maxDevices != null && maxDevices! > 0;

  bool get isAtConnectionLimit {
    final active = connectedSessions;
    final max = maxDevices;
    if (active == null || max == null || max <= 0) {
      return false;
    }
    return active >= max;
  }

  int? get remainingConnections {
    final active = connectedSessions;
    final max = maxDevices;
    if (active == null || max == null) {
      return null;
    }
    final left = max - active;
    return left < 0 ? 0 : left;
  }

  double? get connectionsUsageRatio {
    final active = connectedSessions;
    final max = maxDevices;
    if (active == null || max == null || max <= 0) {
      return null;
    }
    return (active / max).clamp(0.0, 1.0);
  }

  UserProfile copyWith({
    String? fullName,
    String? planName,
    String? accountStatus,
    DateTime? expiresAt,
    int? maxDevices,
    int? connectedSessions,
    DateTime? lastVerifiedAt,
    String? subscriptionSource,
    String? email,
    String? photoUrl,
  }) {
    return UserProfile(
      id: id,
      username: username,
      role: role,
      mfaEnabled: mfaEnabled,
      fullName: fullName ?? this.fullName,
      planName: planName ?? this.planName,
      accountStatus: accountStatus ?? this.accountStatus,
      expiresAt: expiresAt ?? this.expiresAt,
      maxDevices: maxDevices ?? this.maxDevices,
      connectedSessions: connectedSessions ?? this.connectedSessions,
      lastVerifiedAt: lastVerifiedAt ?? this.lastVerifiedAt,
      subscriptionSource: subscriptionSource ?? this.subscriptionSource,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }

  UserProfile mergeSubscription(AccountSubscription sub) {
    // No mezclar activeConnections/maxConnections de XUI (streams) con el
    // contador de dispositivos con sesión que muestra el perfil.
    return copyWith(
      fullName: sub.displayName ?? fullName,
      accountStatus: sub.status ?? accountStatus,
      expiresAt: sub.expiresAt ?? expiresAt,
      maxDevices: sub.maxDevices ?? maxDevices,
      connectedSessions: sub.activeDevices ?? connectedSessions,
      lastVerifiedAt: sub.lastVerifiedAt ?? lastVerifiedAt,
      subscriptionSource: sub.source ?? subscriptionSource,
    );
  }

  UserProfile mergeDeviceQuota(DeviceQuota quota) {
    return copyWith(
      maxDevices: quota.limit ?? maxDevices,
      connectedSessions: quota.used ?? connectedSessions,
    );
  }
}

/// Resultado de login que la UI puede mostrar. El token de enrolamiento no sale de aquí.
sealed class LoginOutcome {
  const LoginOutcome();
}

final class LoginSuccess extends LoginOutcome {
  const LoginSuccess(this.profile);

  final UserProfile profile;
}

final class LoginRejected extends LoginOutcome {
  const LoginRejected();
}
