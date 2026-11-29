import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/routes.dart';
import '../../core/prefs.dart';
import 'auth_provider.dart';
import 'perfil_model.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // No se puede navegar durante el build.
    WidgetsBinding.instance.addPostFrameCallback((_) => _decidirRuta());
  }

  Future<void> _decidirRuta() async {
    final auth = context.read<AuthProvider>();
    var ruta = Rutas.login;
    if (!auth.haySesion) {
      if (!await Prefs.onboardingVisto()) ruta = Rutas.onboarding;
    } else {
      try {
        await auth.cargarPerfil();
        ruta = Rutas.homePara(auth.perfil!.rol);
      } on PostgrestException {
        // Hay respuesta pero no perfil: sesión vencida o cuenta borrada.
        await _cerrarSesionLocal(auth);
      } on AuthException {
        await _cerrarSesionLocal(auth);
      } catch (_) {
        // Sin internet: usa el rol guardado.
        final rol = await Prefs.leerRol();
        if (rol != null) ruta = Rutas.homePara(Rol.values.byName(rol));
      }
    }
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, ruta);
  }

  Future<void> _cerrarSesionLocal(AuthProvider auth) async {
    try {
      await auth.cerrarSesion();
    } catch (_) {
      // Igual se va al login.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Mismo tamaño que el splash nativo.
            SvgPicture.asset('assets/logo.svg', width: 192, height: 192),
            const SizedBox(height: 32),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
