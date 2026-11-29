import 'package:material_ui/material_ui.dart';

import '../features/auth/login_screen.dart';
import '../features/auth/onboarding_screen.dart';
import '../features/auth/perfil_model.dart';
import '../features/auth/registro_mecanico_screen.dart';
import '../features/auth/registro_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/cliente/home_cliente_screen.dart';
import '../features/cliente/mis_vehiculos_screen.dart';
import '../features/cliente/nuevo_aviso_screen.dart';
import '../features/cliente/seguimiento_screen.dart';
import '../features/mecanico/detalle_aviso_screen.dart';
import '../features/mecanico/perfil_mecanico_screen.dart';
import '../features/mecanico/servicio_activo_screen.dart';
import '../features/servicio/calificar_screen.dart';
import '../features/servicio/historial_screen.dart';
import '../features/cliente/nuevo_vehiculo_screen.dart';
import '../features/mecanico/home_mecanico_screen.dart';

abstract final class Rutas {
  static const splash = '/';
  static const onboarding = '/bienvenida';
  static const login = '/login';
  static const registro = '/registro';
  static const homeCliente = '/cliente';
  static const homeMecanico = '/mecanico';
  static const misVehiculos = '/cliente/vehiculos';
  static const nuevoVehiculo = '/cliente/vehiculos/nuevo';

  /// Argumento: falla preseleccionada (opcional). Regresa las fotos fallidas (int).
  static const nuevoAviso = '/cliente/aviso';

  /// Argumento: true si viene del registro.
  static const registroMecanico = '/mecanico/registro';

  /// Argumento: el aviso (Servicio).
  static const detalleAviso = '/mecanico/aviso';
  static const servicioActivo = '/mecanico/servicio';

  /// Argumento: id del mecánico.
  static const perfilMecanico = '/mecanico/perfil';
  static const seguimiento = '/cliente/seguimiento';

  /// Argumento: el Servicio finalizado.
  static const calificar = '/servicio/calificar';

  /// Argumento: el Rol del usuario.
  static const historial = '/servicio/historial';

  static final Map<String, WidgetBuilder> mapa = {
    splash: (_) => const SplashScreen(),
    onboarding: (_) => const OnboardingScreen(),
    login: (_) => const LoginScreen(),
    registro: (_) => const RegistroScreen(),
    homeCliente: (_) => const HomeClienteScreen(),
    homeMecanico: (_) => const HomeMecanicoScreen(),
    misVehiculos: (_) => const MisVehiculosScreen(),
    nuevoVehiculo: (_) => const NuevoVehiculoScreen(),
    nuevoAviso: (_) => const NuevoAvisoScreen(),
    registroMecanico: (_) => const RegistroMecanicoScreen(),
    detalleAviso: (_) => const DetalleAvisoScreen(),
    servicioActivo: (_) => const ServicioActivoScreen(),
    perfilMecanico: (_) => const PerfilMecanicoScreen(),
    seguimiento: (_) => const SeguimientoScreen(),
    calificar: (_) => const CalificarScreen(),
    historial: (_) => const HistorialScreen(),
  };

  static String homePara(Rol rol) =>
      rol == Rol.mecanico ? homeMecanico : homeCliente;
}
