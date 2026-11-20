enum SupportReportCategory {
  channelNoSignal,
  movieNotPlaying,
  audioIssues,
  connectionIssues,
  loginError,
  appIssues,
}

extension SupportReportCategoryLabel on SupportReportCategory {
  String get labelEs => switch (this) {
    SupportReportCategory.channelNoSignal => 'Canal sin señal',
    SupportReportCategory.movieNotPlaying => 'Película que no reproduce',
    SupportReportCategory.audioIssues => 'Problemas de audio',
    SupportReportCategory.connectionIssues => 'Problemas de conexión',
    SupportReportCategory.loginError => 'Error de inicio de sesión',
    SupportReportCategory.appIssues => 'Problemas con la aplicación',
  };

  String get labelEn => switch (this) {
    SupportReportCategory.channelNoSignal => 'Channel with no signal',
    SupportReportCategory.movieNotPlaying => 'Movie will not play',
    SupportReportCategory.audioIssues => 'Audio issues',
    SupportReportCategory.connectionIssues => 'Connection issues',
    SupportReportCategory.loginError => 'Sign-in error',
    SupportReportCategory.appIssues => 'App issues',
  };
}

final class SupportConfig {
  const SupportConfig({
    required this.phoneDisplay,
    required this.phoneDigits,
    required this.phoneE164,
    required this.email,
    required this.hours,
    this.whatsappE164,
  });

  final String phoneDisplay;
  final String phoneDigits;
  final String phoneE164;
  final String email;
  final String hours;
  final String? whatsappE164;

  static const fallback = SupportConfig(
    phoneDisplay: '988 118 021',
    phoneDigits: '988118021',
    phoneE164: '51988118021',
    email: 'soporte@cotasperu.com',
    hours: 'Lunes a sábado · 9:00 a 21:00 (hora Perú)',
    whatsappE164: '51988118021',
  );
}

final class FaqItem {
  const FaqItem({required this.id, required this.question, required this.answer});

  final String id;
  final String question;
  final String answer;
}

abstract final class DefaultFaq {
  static const items = <FaqItem>[
    FaqItem(
      id: 'login',
      question: '¿Cómo iniciar sesión?',
      answer:
          'Abra la app, acepte los términos e ingrese el usuario y la contraseña de su línea COTAS. La sesión se mantiene al cerrar la aplicación.',
    ),
    FaqItem(
      id: 'password',
      question: '¿Cómo cambiar mi contraseña?',
      answer:
          'La contraseña de la línea se administra con COTAS. Contacte a soporte por WhatsApp o teléfono para solicitar el cambio.',
    ),
    FaqItem(
      id: 'channel',
      question: '¿Por qué no puedo reproducir un canal?',
      answer:
          'Verifique su conexión Wi‑Fi/datos, que su plan esté activo y que no haya alcanzado el máximo de conexiones. Si el problema continúa, reporte «Canal sin señal».',
    ),
    FaqItem(
      id: 'movie',
      question: '¿Por qué una película no carga?',
      answer:
          'Compruebe la red y reintente. Si solo falla un título, puede ser un problema del contenido; reporte «Película que no reproduce».',
    ),
    FaqItem(
      id: 'device',
      question: '¿Cómo registrar otro dispositivo?',
      answer:
          'Instale COTAS IPTV e inicie sesión con su misma línea. El plan limita el número de conexiones simultáneas; consulte Perfil para ver el máximo permitido.',
    ),
    FaqItem(
      id: 'update',
      question: '¿Cómo actualizar la aplicación?',
      answer:
          'Cuando exista una nueva versión, recibirá un aviso si tiene activadas las notificaciones de actualizaciones. Instale desde el mecanismo de actualización Android indicado por COTAS.',
    ),
    FaqItem(
      id: 'renew',
      question: '¿Cómo renovar mi suscripción?',
      answer:
          'La renovación se gestiona con COTAS (no dentro de esta app). Contacte a soporte o su canal de atención habitual antes del vencimiento.',
    ),
  ];
}
