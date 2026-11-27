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
          'Abra la app e ingrese su usuario y contraseña. La sesión se mantiene al cerrar la aplicación.',
    ),
    FaqItem(
      id: 'password',
      question: '¿Cómo cambiar mi contraseña?',
      answer:
          'El cambio de contraseña no se hace dentro de la app. Escríbanos por WhatsApp o llame a soporte para solicitarlo.',
    ),
    FaqItem(
      id: 'channel',
      question: '¿Por qué no puedo reproducir un canal?',
      answer:
          'Revise que el teléfono tenga conexión Wi‑Fi o datos móviles. Si el problema continúa, contacte a soporte.',
    ),
    FaqItem(
      id: 'movie',
      question: '¿Por qué una película no carga?',
      answer:
          'Compruebe la conexión y vuelva a intentarlo. Si solo falla ese título, contacte a soporte.',
    ),
    FaqItem(
      id: 'device',
      question: '¿Cómo usar la app en otro teléfono?',
      answer:
          'Instale la aplicación en el otro teléfono e inicie sesión con el mismo usuario. En Perfil puede ver los dispositivos vinculados.',
    ),
    FaqItem(
      id: 'update',
      question: '¿Cómo actualizar la aplicación?',
      answer:
          'Cuando haya una nueva versión, instálela desde el mismo lugar donde obtuvo la app.',
    ),
    FaqItem(
      id: 'renew',
      question: '¿Cómo contacto a soporte?',
      answer:
          'Use WhatsApp, la llamada o el correo que aparecen en Soporte. El horario de atención se muestra en esa misma pantalla.',
    ),
  ];
}
