import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/onboarding/domain/external_actions.dart';
import 'package:appcotasiptv/features/support/application/support_controller.dart';
import 'package:appcotasiptv/features/support/domain/support_models.dart';
import 'package:flutter/material.dart';

class SupportPage extends StatefulWidget {
  const SupportPage({
    super.key,
    required this.support,
    required this.username,
    this.actions,
  });

  final SupportController support;
  final String username;
  final ExternalActions? actions;

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  late final ExternalActions _actions =
      widget.actions ?? UrlLauncherActions();
  String? _message;

  @override
  void initState() {
    super.initState();
    widget.support.load();
  }

  Future<void> _call() async {
    final uri = Uri(scheme: 'tel', path: widget.support.config.phoneDigits);
    final ok = await _actions.openUri(uri);
    if (!mounted) return;
    setState(() => _message = ok ? null : 'No se pudo abrir el marcador.');
  }

  Future<void> _whatsApp() async {
    final phone =
        widget.support.config.whatsappE164 ?? widget.support.config.phoneE164;
    final app = Uri.parse('whatsapp://send?phone=$phone');
    if (await _actions.openUri(app)) {
      if (mounted) setState(() => _message = null);
      return;
    }
    final ok = await _actions.openUri(Uri.parse('https://wa.me/$phone'));
    if (!mounted) return;
    setState(() => _message = ok ? null : 'No se pudo abrir WhatsApp.');
  }

  Future<void> _email() async {
    final email = widget.support.config.email.trim();
    if (email.isEmpty) {
      setState(() => _message = 'El correo de soporte no está configurado.');
      return;
    }
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: {'subject': 'Soporte de la aplicación'},
    );
    final ok = await _actions.openUri(uri);
    if (!mounted) return;
    setState(() => _message = ok ? null : 'No se pudo abrir el correo.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.support,
      builder: (context, _) {
        final config = widget.support.config;
        return Scaffold(
          key: const Key('support-page'),
          appBar: AppBar(title: Text(UiText.accountSupport)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(
                UiText.supportHint,
                style: const TextStyle(height: 1.4, fontSize: 15),
              ),
              const SizedBox(height: 20),
              _SupportAction(
                key: const Key('support-whatsapp'),
                icon: Icons.chat_rounded,
                title: UiText.supportWhatsApp,
                subtitle: config.phoneDisplay,
                onTap: _whatsApp,
              ),
              const SizedBox(height: 10),
              _SupportAction(
                key: const Key('support-call'),
                icon: Icons.phone_rounded,
                title: UiText.supportPhone,
                subtitle: config.phoneDisplay,
                onTap: _call,
              ),
              const SizedBox(height: 10),
              _SupportAction(
                key: const Key('support-email'),
                icon: Icons.email_outlined,
                title: UiText.supportEmail,
                subtitle: config.email.isEmpty
                    ? UiText.notAvailable
                    : config.email,
                onTap: _email,
              ),
              const SizedBox(height: 10),
              _SupportAction(
                icon: Icons.schedule_outlined,
                title: UiText.supportHours,
                subtitle: config.hours,
                onTap: () {},
              ),
              const SizedBox(height: 20),
              _SupportAction(
                key: const Key('support-faq'),
                icon: Icons.help_outline,
                title: UiText.supportFaq,
                subtitle: '${widget.support.faq.length} preguntas',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FaqPage(items: widget.support.faq),
                    ),
                  );
                },
              ),
              if (_message != null) ...[
                const SizedBox(height: 16),
                Text(
                  _message!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class FaqPage extends StatelessWidget {
  const FaqPage({super.key, required this.items});

  final List<FaqItem> items;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(UiText.supportFaq)),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return ExpansionTile(
            key: Key('faq-${item.id}'),
            title: Text(
              item.question,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Text(item.answer, style: const TextStyle(height: 1.4)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SupportAction extends StatelessWidget {
  const _SupportAction({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: CotasBrand.blue.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: CotasBrand.blueBright),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: scheme.onSurface.withValues(alpha: 0.65),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurface.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

abstract final class CotasBrand {
  static const blue = Color(0xFF087BFF);
  static const blueBright = Color(0xFF3DA2FF);
}
