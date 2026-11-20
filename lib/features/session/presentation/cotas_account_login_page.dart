import 'package:appcotasiptv/app/app_dependencies.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/onboarding/domain/onboarding_constants.dart';
import 'package:appcotasiptv/features/onboarding/presentation/widgets/onboarding_field.dart';
import 'package:appcotasiptv/features/onboarding/presentation/widgets/onboarding_primary_button.dart';
import 'package:appcotasiptv/features/session/application/google_identity_client.dart';
import 'package:appcotasiptv/features/session/application/session_controller.dart';
import 'package:flutter/material.dart';

int _sceneCache(BuildContext context) {
  final ratio = MediaQuery.devicePixelRatioOf(context);
  final scaled = (MediaQuery.sizeOf(context).width * (ratio > 0 ? ratio : 1)).round();
  if (scaled < 360) {
    return 360;
  }
  if (scaled > 720) {
    return 720;
  }
  return scaled;
}

class CotasAccountLoginPage extends StatefulWidget {
  const CotasAccountLoginPage({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<CotasAccountLoginPage> createState() => _CotasAccountLoginPageState();
}

class _CotasAccountLoginPageState extends State<CotasAccountLoginPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _linkPassword = TextEditingController();
  bool _obscure = true;
  bool _obscureLink = true;
  bool _googleBusy = false;
  bool _registering = false;

  SessionController get _session => widget.dependencies.sessionController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      precacheImage(const AssetImage(OnboardingAssets.loginBackdrop), context);
      precacheImage(const AssetImage(OnboardingAssets.logo), context);
      precacheImage(const AssetImage(OnboardingAssets.googleMark), context);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _linkPassword.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    if (_registering) {
      await _session.registerAccount(
        displayName: _name.text,
        email: _email.text,
        password: _password.text,
      );
    } else {
      await _session.loginWithEmail(email: _email.text, password: _password.text);
    }
    if (_session.phase == SessionPhase.authenticated) {
      _password.clear();
    }
  }

  Future<void> _submitLink() async {
    await _session.linkGoogleAccount(
      _linkPassword.text,
      refreshIdToken: _freshGoogleToken,
    );
    if (_session.phase == SessionPhase.authenticated) {
      _linkPassword.clear();
    }
  }

  Future<String?> _freshGoogleToken() async {
    try {
      return await widget.dependencies.googleIdentity.requestIdToken();
    } on GoogleIdentityException {
      return null;
    }
  }

  Future<void> _google() async {
    if (_googleBusy || _session.phase == SessionPhase.submitting) {
      return;
    }
    final google = widget.dependencies.googleIdentity;
    if (!google.isConfigured) {
      _session.reportLocalFailure(UiText.accountLoginGoogleMissing);
      return;
    }
    setState(() => _googleBusy = true);
    try {
      final idToken = await google.requestIdToken();
      if (!mounted || idToken == null) {
        return;
      }
      await _session.loginWithGoogleIdToken(idToken);
      if (_session.phase == SessionPhase.authenticated) {
        await _session.rememberPresentation(
          email: google.accountEmail,
          photoUrl: google.accountPhotoUrl,
        );
      }
    } on GoogleIdentityException {
      if (!mounted) {
        return;
      }
      _session.reportLocalFailure(UiText.accountLoginGoogleFailed);
    } finally {
      if (mounted) {
        setState(() => _googleBusy = false);
      }
    }
  }

  void _toggleRegister() {
    setState(() => _registering = !_registering);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('cotas-account-login'),
      backgroundColor: Colors.black,
      body: ListenableBuilder(
        listenable: _session,
        builder: (context, _) {
          final submitting =
              _session.phase == SessionPhase.submitting || _googleBusy;
          final link = _session.googleLinkRequired;
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                OnboardingAssets.loginBackdrop,
                fit: BoxFit.cover,
                cacheWidth: _sceneCache(context),
                filterQuality: FilterQuality.low,
              ),
              const ColoredBox(color: Color(0xB3061426)),
              SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              children: [
                Image.asset(
                  OnboardingAssets.logo,
                  height: 64,
                  cacheHeight: 192,
                  filterQuality: FilterQuality.medium,
                  semanticLabel: 'COTAS TV',
                ),
                const SizedBox(height: 28),
                Text(
                  link
                      ? UiText.accountLinkTitle
                      : _registering
                      ? UiText.accountRegister
                      : UiText.accountLoginTitle,
                  style: const TextStyle(
                    color: OnboardingColors.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  link ? UiText.accountLinkBody : UiText.accountLoginSubtitle,
                  style: const TextStyle(
                    color: OnboardingColors.textSecondary,
                    fontSize: 15,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 24),
                if (!link) ...[
                  if (_registering) ...[
                    OnboardingField(
                      key: const Key('cotas-register-name'),
                      label: UiText.accountRegisterName,
                      hint: UiText.accountRegisterName,
                      icon: Icons.person_outline,
                      controller: _name,
                      enabled: !submitting,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                    ),
                    const SizedBox(height: 14),
                  ],
                  OnboardingField(
                    key: const Key('cotas-login-email'),
                    label: UiText.accountLoginEmail,
                    hint: 'usuario@correo.com',
                    icon: Icons.mail_outline,
                    controller: _email,
                    enabled: !submitting,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                  ),
                  const SizedBox(height: 14),
                  OnboardingField(
                    key: const Key('cotas-login-password'),
                    label: UiText.accountLoginPassword,
                    hint: UiText.accountLoginPassword,
                    icon: Icons.lock_outline,
                    controller: _password,
                    enabled: !submitting,
                    obscureText: _obscure,
                    onToggleObscure: () => setState(() => _obscure = !_obscure),
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                  ),
                ] else
                  OnboardingField(
                    key: const Key('cotas-link-password'),
                    label: UiText.accountLoginPassword,
                    hint: UiText.accountLoginPassword,
                    icon: Icons.lock_outline,
                    controller: _linkPassword,
                    enabled: !submitting,
                    obscureText: _obscureLink,
                    onToggleObscure: () =>
                        setState(() => _obscureLink = !_obscureLink),
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                  ),
                if (_session.message != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _session.message!,
                    key: const Key('cotas-login-error'),
                    style: const TextStyle(color: OnboardingColors.error),
                  ),
                ],
                const SizedBox(height: 20),
                OnboardingPrimaryButton(
                  key: const Key('cotas-login-submit'),
                  label: link
                      ? UiText.accountLinkSubmit
                      : _registering
                      ? UiText.accountRegister
                      : UiText.accountLoginSubmit,
                  loading: submitting,
                  onPressed: link ? _submitLink : _submitEmail,
                ),
                if (link) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    key: const Key('cotas-link-cancel'),
                    onPressed: submitting ? null : _session.cancelGoogleLink,
                    child: Text(UiText.cancel),
                  ),
                ] else ...[
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Expanded(child: Divider(color: OnboardingColors.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          UiText.accountLoginOr,
                          style: const TextStyle(color: OnboardingColors.textSecondary),
                        ),
                      ),
                      const Expanded(child: Divider(color: OnboardingColors.border)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                      key: const Key('cotas-login-google'),
                      onPressed: submitting ? null : _google,
                      icon: Image.asset(
                        OnboardingAssets.googleMark,
                        width: 18,
                        height: 18,
                      ),
                      label: Text(UiText.accountLoginGoogle),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: OnboardingColors.textPrimary,
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
                        side: const BorderSide(color: OnboardingColors.border),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: const StadiumBorder(),
                      ),
                    ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    key: const Key('cotas-login-register'),
                    onPressed: submitting ? null : _toggleRegister,
                    child: Text(
                      _registering ? UiText.accountLoginTitle : UiText.accountRegister,
                    ),
                  ),
                ],
              ],
            ),
              ),
            ],
          );
        },
      ),
    );
  }
}
