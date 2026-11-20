import 'package:appcotasiptv/features/session/domain/credential_rules.dart';

final class AccountFormErrors {
  const AccountFormErrors({
    this.username,
    this.password,
    this.terms,
    this.form,
  });

  final String? username;
  final String? password;
  final String? terms;
  final String? form;

  bool get hasErrors =>
      username != null || password != null || terms != null || form != null;
}

AccountFormErrors validateAccountForm({
  required String username,
  required String password,
  required bool termsAccepted,
}) {
  final credential = credentialValidationError(
    username: username,
    password: password,
  );
  String? usernameError;
  String? passwordError;
  if (credential != null) {
    final user = username.trim();
    if (password.isEmpty || password.length > 128) {
      passwordError = 'Ingresa tu contraseña.';
    }
    if (user.length < 3 || user.length > 64) {
      usernameError = 'Completa el usuario de tu línea.';
    } else if (credential.contains('correo') || credential.contains('espacios')) {
      usernameError = credential;
    } else if (passwordError == null) {
      usernameError = credential;
    }
  }
  final termsError = termsAccepted
      ? null
      : 'Debes aceptar los términos y condiciones para continuar.';

  String? form;
  if (usernameError != null || passwordError != null) {
    form = 'Completa los campos obligatorios.';
  } else if (termsError != null) {
    form = termsError;
  }

  return AccountFormErrors(
    username: usernameError,
    password: passwordError,
    terms: termsError,
    form: form,
  );
}
