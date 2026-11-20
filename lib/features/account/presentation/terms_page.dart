import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:flutter/material.dart';

/// Términos y condiciones de uso del servicio COTAS IPTV.
class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  static const _sections = <({String title, String body})>[
    (
      title: '1. Intermediario',
      body:
          'COTAS TV es solo un intermediario. La aplicación permite que el '
          'cliente se conecte a sus propios servicios de televisión, películas '
          'y series. COTAS TV no es el proveedor de esos contenidos ni opera '
          'los servidores de terceros que usted configure.',
    ),
    (
      title: '2. Su cuenta',
      body:
          'El correo identifica al cliente dentro de la aplicación. Las '
          'credenciales de STREAM CODE o del servicio COTAS las aporta usted '
          'y se usan únicamente para establecer esa conexión.',
    ),
    (
      title: '3. Contenido de terceros',
      body:
          'La disponibilidad, la calidad y los derechos del contenido dependen '
          'del servicio al que usted se conecte. COTAS TV no modifica ni '
          'garantiza ese catálogo.',
    ),
    (
      title: '4. Uso',
      body:
          'Usted es responsable de conectarse solo a servicios y contenidos '
          'para los que tenga autorización. No utilice la aplicación para '
          'redistribuir señales.',
    ),
    (
      title: '5. Contacto',
      body:
          'Para consultas sobre la aplicación, use la sección Soporte.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      key: const Key('terms-page'),
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(UiText.settingsTerms),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'COTAS TV',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Términos y condiciones de uso',
                style: TextStyle(
                  color: CotasColors.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 20),
              for (final section in _sections) ...[
                Text(
                  section.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  section.body,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                    height: 1.5,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 18),
              ],
              Text(
                'Texto provisional sujeto a revisión legal de COTAS PERÚ S.A.C.',
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
