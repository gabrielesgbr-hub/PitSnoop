import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/prefs.dart';
import 'auth_provider.dart';
import 'perfil_model.dart';

/// Decide a dónde entrar: login, o el home según el rol si ya hay sesión.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _decidirRuta();
  }

  Future<void> _decidirRuta() async {
    final auth = context.read<AuthProvider>();
    var ruta = Rutas.login;
    if (auth.haySesion) {
      try {
        await auth.cargarPerfil();
        ruta = Rutas.homePara(auth.perfil!.rol);
      } catch (_) {
        // Sin internet: usamos el rol guardado en el dispositivo.
        final rol = await Prefs.leerRol();
        if (rol != null) ruta = Rutas.homePara(Rol.values.byName(rol));
      }
    }
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, ruta);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
