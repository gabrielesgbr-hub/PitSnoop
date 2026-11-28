import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias simples guardadas en el dispositivo (shared_preferences).
abstract final class Prefs {
  static const _claveRol = 'rol';

  /// Guarda el rol para poder abrir la app sin internet.
  static Future<void> guardarRol(String rol) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claveRol, rol);
  }

  static Future<String?> leerRol() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_claveRol);
  }

  static Future<void> borrarRol() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_claveRol);
  }
}
