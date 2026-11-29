import 'package:shared_preferences/shared_preferences.dart';

abstract final class Prefs {
  static const _claveRol = 'rol';
  static const _claveRadio = 'radio_busqueda_km';
  static const _claveOnboarding = 'onboarding_visto';

  static Future<bool> onboardingVisto() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_claveOnboarding) ?? false;
  }

  static Future<void> marcarOnboardingVisto() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_claveOnboarding, true);
  }

  /// Regla de negocio: radio por defecto de 10 km.
  static const radioPorDefectoKm = 10;

  static Future<int> leerRadioKm() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_claveRadio) ?? radioPorDefectoKm;
  }

  static Future<void> guardarRadioKm(int km) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_claveRadio, km);
  }

  /// Para abrir la app sin internet.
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
