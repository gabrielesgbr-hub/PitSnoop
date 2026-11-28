/// Validadores compartidos por los formularios de login y registro.
String? validarEmail(String? valor) {
  final texto = valor?.trim() ?? '';
  if (texto.isEmpty) return 'Escribe tu correo';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(texto)) {
    return 'Correo no válido';
  }
  return null;
}

String? validarPassword(String? valor) {
  if (valor == null || valor.isEmpty) return 'Escribe tu contraseña';
  if (valor.length < 6) return 'Mínimo 6 caracteres';
  return null;
}
