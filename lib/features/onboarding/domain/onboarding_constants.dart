import 'package:flutter/material.dart';

/// Paleta del flujo de bienvenida (especificación UX 1.0).
abstract final class OnboardingColors {
  static const midnight = Color(0xFF061426);
  static const electric = Color(0xFF087BFF);
  static const brandOrange = Color(0xFFFF6A00);
  static const textPrimary = Color(0xFFF4F7FB);
  static const textSecondary = Color(0xFFA8BBD2);
  static const field = Color(0xFF0D2036);
  static const border = Color(0xFF314A67);
  static const error = Color(0xFFFF8A80);
  static const success = Color(0xFF66BB6A);
  static const bubble = Color(0xFFF4F7FB);
  static const bubbleText = Color(0xFF0D2036);
}

/// Canales oficiales. El correo y las URLs legales quedan vacíos hasta confirmación.
abstract final class SupportChannels {
  static const phoneDisplay = '988 118 021';
  static const phoneDigits = '988118021';
  static const phoneE164 = '51988118021';
  static const countryPrefix = '+51';

  /// Vacío a propósito: no inventar dirección (ONB-12).
  static const supportEmail = '';

  /// Vacío hasta que producto entregue URLs vigentes.
  static const termsUrl = '';
  static const privacyUrl = '';

  /// Versión registrada con la aceptación local hasta recibir documentos finales.
  static const termsVersion = 'pending-1.0';

  static bool get hasSupportEmail => supportEmail.trim().isNotEmpty;
  static bool get hasTermsUrl => termsUrl.trim().isNotEmpty;
  static bool get hasPrivacyUrl => privacyUrl.trim().isNotEmpty;
}

abstract final class OnboardingAssets {
  static const logo = 'assets/branding/logo_cotas.png';
  static const loginBackdrop = 'assets/branding/login_backdrop.png';
  static const streamCard = 'assets/branding/stream_card.png';
  static const streamAccess = 'assets/branding/stream_access.png';
  static const cotasCard = 'assets/branding/cotas_card.png';
  static const cotasAccess = 'assets/branding/cotas_access.png';
  static const googleMark = 'assets/branding/google_g.png';
  static const loginIcon = 'assets/branding/icon_login.png';
  static const streamIcon = 'assets/branding/icon_stream.png';
  static const appIcon = 'assets/branding/app_icon.png';
  static const nuevoBadge = 'assets/branding/badge_nuevo.png';
  static const channelMaintenance = 'assets/branding/channel_maintenance.jpg';
}
