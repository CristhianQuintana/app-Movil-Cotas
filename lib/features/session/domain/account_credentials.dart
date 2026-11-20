final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Login de la cuenta COTAS (correo). No aplica al usuario de línea XUI.
String? accountLoginValidationError({
  required String email,
  required String password,
}) {
  final value = email.trim();
  if (value.isEmpty || value.length > 254 || !_emailPattern.hasMatch(value)) {
    return 'Ingresa un correo válido.';
  }
  if (password.isEmpty || password.length > 128) {
    return 'Ingresa tu contraseña.';
  }
  return null;
}

/// Alta de cuenta COTAS. La contraseña sigue el mínimo comunicado por el backend.
String? accountRegisterValidationError({
  required String displayName,
  required String email,
  required String password,
}) {
  final name = displayName.trim();
  if (name.isEmpty || name.length > 80) {
    return 'Ingresa tu nombre.';
  }
  final emailError = accountLoginValidationError(email: email, password: 'placeholder');
  if (emailError != null) {
    return emailError;
  }
  if (password.length < 12 || password.length > 128) {
    return 'La contraseña debe tener al menos 12 caracteres.';
  }
  return null;
}
