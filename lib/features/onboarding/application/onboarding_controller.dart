import 'dart:async';

import 'package:appcotasiptv/features/onboarding/data/onboarding_store.dart';
import 'package:appcotasiptv/features/onboarding/domain/external_actions.dart';
import 'package:appcotasiptv/features/onboarding/domain/onboarding_constants.dart';
import 'package:appcotasiptv/features/onboarding/domain/onboarding_validation.dart';
import 'package:appcotasiptv/features/session/application/session_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

enum OnboardingStep { welcome, account, support }

final class OnboardingController extends ChangeNotifier {
  OnboardingController({
    required OnboardingStore store,
    required SessionController session,
    required this.externalActions,
    DateTime Function()? now,
  }) : _store = store,
       _session = session,
       _now = now ?? DateTime.now;

  final OnboardingStore _store;
  final SessionController _session;
  final ExternalActions externalActions;
  final DateTime Function() _now;

  bool ready = false;
  bool completed = false;
  OnboardingStep step = OnboardingStep.welcome;
  AccountFormErrors? fieldErrors;
  String? bannerMessage;
  bool termsAccepted = false;
  bool obscurePassword = true;
  String username = '';
  String password = '';
  bool finishing = false;

  Future<void> load() async {
    completed = await _store.isCompleted();
    ready = true;
    _alignStepWithSession();
    notifyListeners();
  }

  /// Llamar después de `session.restore()` para no dejar al usuario en bienvenida ya autenticado.
  void alignAfterSessionRestore() {
    _alignStepWithSession();
    notifyListeners();
  }

  void _alignStepWithSession() {
    final authenticated =
        _session.phase == SessionPhase.authenticated &&
        _session.profile != null;
    if (authenticated) {
      // Con sesión válida no se vuelve a pedir usuario/contraseña.
      if (!completed) {
        step = OnboardingStep.support;
      }
      return;
    }
    // Sin sesión: siempre desde bienvenida (el flag completed se limpia al logout).
    step = OnboardingStep.welcome;
  }

  /// Si al restaurar hay sesión pero faltaba el flag de onboarding, lo cierra.
  Future<void> ensureCompletedForRestoredSession() async {
    if (completed) {
      return;
    }
    final authenticated =
        _session.phase == SessionPhase.authenticated &&
        _session.profile != null;
    if (!authenticated) {
      return;
    }
    try {
      await _store.markCompleted();
    } catch (_) {}
    completed = true;
    notifyListeners();
  }

  /// Vuelve a mostrar Bienvenida → Cuenta → Soporte tras cerrar sesión.
  Future<void> resetForSignedOut() async {
    await _store.clearCompleted();
    completed = false;
    step = OnboardingStep.welcome;
    fieldErrors = null;
    bannerMessage = null;
    termsAccepted = false;
    obscurePassword = true;
    username = '';
    password = '';
    finishing = false;
    notifyListeners();
  }

  void goToWelcome() {
    step = OnboardingStep.welcome;
    bannerMessage = null;
    notifyListeners();
  }

  void goToAccount() {
    step = OnboardingStep.account;
    bannerMessage = null;
    notifyListeners();
  }

  void goBack() {
    switch (step) {
      case OnboardingStep.welcome:
        break;
      case OnboardingStep.account:
        step = OnboardingStep.welcome;
        bannerMessage = null;
        fieldErrors = null;
        break;
      case OnboardingStep.support:
        // Tras login no se vuelve al formulario: evita re-login lento.
        // Solo vuelve a bienvenida si hace falta; se queda en soporte.
        break;
    }
    notifyListeners();
  }

  void setUsername(String value) {
    username = value;
  }

  void setPassword(String value) {
    password = value;
  }

  void setTermsAccepted(bool value) {
    termsAccepted = value;
    if (value && fieldErrors?.terms != null) {
      fieldErrors = AccountFormErrors(
        username: fieldErrors?.username,
        password: fieldErrors?.password,
      );
    }
    notifyListeners();
  }

  void toggleObscurePassword() {
    obscurePassword = !obscurePassword;
    notifyListeners();
  }

  /// Valida localmente y autentica contra el backend COTAS.
  Future<bool> submitAccount() async {
    if (_session.phase == SessionPhase.submitting) {
      return false;
    }
    final errors = validateAccountForm(
      username: username,
      password: password,
      termsAccepted: termsAccepted,
    );
    if (errors.hasErrors) {
      fieldErrors = errors;
      bannerMessage = errors.form;
      notifyListeners();
      return false;
    }
    fieldErrors = null;
    bannerMessage = null;
    notifyListeners();

    await _session.login(username: username.trim(), password: password);
    if (_session.phase != SessionPhase.authenticated ||
        _session.profile == null) {
      password = '';
      bannerMessage =
          _session.message ??
          'No se pudo iniciar sesión. Verifique sus datos e intente de nuevo.';
      notifyListeners();
      return false;
    }

    await _store.writeTermsAcceptance(
      version: SupportChannels.termsVersion,
      acceptedAt: _now(),
    );
    password = '';
    step = OnboardingStep.support;
    bannerMessage = null;
    notifyListeners();
    return true;
  }

  Future<void> finishOnboarding() async {
    if (finishing || completed) {
      return;
    }
    finishing = true;
    notifyListeners();
    try {
      await _store.markCompleted();
      completed = true;
    } catch (_) {
      // Si falla el flag local, igual entramos al catálogo (sesión ya válida).
      completed = true;
    } finally {
      finishing = false;
      notifyListeners();
      // Limpieza ligera en el siguiente frame: no bloquea el paso a Home.
      scheduleMicrotask(() {
        PaintingBinding.instance.imageCache.clearLiveImages();
      });
    }
  }

  Future<String?> openWhatsApp() async {
    final app = Uri.parse('whatsapp://send?phone=${SupportChannels.phoneE164}');
    if (await externalActions.openUri(app)) {
      return null;
    }
    final web = Uri.parse('https://wa.me/${SupportChannels.phoneE164}');
    if (await externalActions.openUri(web)) {
      return null;
    }
    return 'No se pudo abrir WhatsApp. Inténtalo más tarde.';
  }

  Future<String?> openPhoneDialer() async {
    final uri = Uri(scheme: 'tel', path: SupportChannels.phoneDigits);
    if (await externalActions.openUri(uri)) {
      return null;
    }
    return 'No se pudo abrir el marcador.';
  }

  Future<String?> openSupportEmail() async {
    if (!SupportChannels.hasSupportEmail) {
      return 'El correo de soporte aún no está configurado.';
    }
    final uri = Uri(
      scheme: 'mailto',
      path: SupportChannels.supportEmail,
      queryParameters: {'subject': 'Soporte COTAS IPTV'},
    );
    if (await externalActions.openUri(uri)) {
      return null;
    }
    return 'No se pudo abrir la aplicación de correo.';
  }

  Future<String?> openTerms() async {
    if (!SupportChannels.hasTermsUrl) {
      return 'Los términos y condiciones aún no están publicados.';
    }
    final uri = Uri.parse(SupportChannels.termsUrl);
    if (await externalActions.openUri(uri)) {
      return null;
    }
    return 'No se pudo abrir el documento.';
  }

  Future<String?> openPrivacy() async {
    if (!SupportChannels.hasPrivacyUrl) {
      return 'La política de privacidad aún no está publicada.';
    }
    final uri = Uri.parse(SupportChannels.privacyUrl);
    if (await externalActions.openUri(uri)) {
      return null;
    }
    return 'No se pudo abrir el documento.';
  }
}
