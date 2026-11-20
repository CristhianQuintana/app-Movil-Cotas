/// Límites del `LoginRequestDto` público (isLength + matches).
/// Acepta letras, dígitos, punto, guion y guion bajo; 3–64 caracteres.
final _usernamePattern = RegExp(r'^[A-Za-z0-9._-]{3,64}$');

String? credentialValidationError({
  required String username,
  required String password,
}) {
  final user = username.trim();
  if (user.length < 3 || user.length > 64) {
    return 'Ingrese el usuario de su línea.';
  }
  if (!_usernamePattern.hasMatch(user)) {
    return 'Use el usuario de su línea COTAS (sin correo ni espacios).';
  }
  if (password.isEmpty || password.length > 128) {
    return 'Ingrese la contraseña de su línea.';
  }
  return null;
}
