import 'package:material_ui/material_ui.dart';

import '../features/auth/login_screen.dart';
import '../features/auth/perfil_model.dart';
import '../features/auth/registro_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/cliente/home_cliente_screen.dart';
import '../features/mecanico/home_mecanico_screen.dart';

/// Rutas nombradas de la app (registradas en `MaterialApp.routes`).
abstract final class Rutas {
  static const splash = '/';
  static const login = '/login';
  static const registro = '/registro';
  static const homeCliente = '/cliente';
  static const homeMecanico = '/mecanico';

  static final Map<String, WidgetBuilder> mapa = {
    splash: (_) => const SplashScreen(),
    login: (_) => const LoginScreen(),
    registro: (_) => const RegistroScreen(),
    homeCliente: (_) => const HomeClienteScreen(),
    homeMecanico: (_) => const HomeMecanicoScreen(),
  };

  static String homePara(Rol rol) =>
      rol == Rol.mecanico ? homeMecanico : homeCliente;
}
