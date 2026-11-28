import '../../core/supabase_client.dart';
import 'perfil_model.dart';

/// Acceso a Supabase Auth y a la tabla `perfiles`.
class AuthRepository {
  Future<void> iniciarSesion(String email, String password) =>
      supabase.auth.signInWithPassword(email: email, password: password);

  /// Crea la cuenta. El trigger `al_crear_usuario` crea el perfil con estos datos.
  /// Regresa `true` si quedó con sesión, `false` si hay que confirmar el correo.
  Future<bool> registrar({
    required String email,
    required String password,
    required String nombre,
    required Rol rol,
    required DateTime fechaNacimiento,
    String? telefono,
  }) async {
    final respuesta = await supabase.auth.signUp(
      email: email,
      password: password,
      data: {
        'rol': rol.name,
        'nombre': nombre,
        'telefono': telefono,
        'fecha_nacimiento': fechaIso(fechaNacimiento),
      },
    );
    return respuesta.session != null;
  }

  Future<Perfil> obtenerPerfil() async {
    final json = await supabase
        .from('perfiles')
        .select()
        .eq('id', supabase.auth.currentUser!.id)
        .single();
    return Perfil.fromJson(json);
  }

  Future<void> cerrarSesion() => supabase.auth.signOut();
}
