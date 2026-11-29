import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_client.dart';
import 'perfil_model.dart';

class AuthRepository {
  Future<void> iniciarSesion(String email, String password) =>
      supabase.auth.signInWithPassword(email: email, password: password);

  /// El trigger `al_crear_usuario` crea el perfil. false = falta confirmar el correo.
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

  Future<Perfil> subirAvatar(File foto) async {
    final uid = supabase.auth.currentUser!.id;
    final ruta = '$uid/avatar.jpg';
    await supabase.storage.from('avatares').upload(
          ruta,
          foto,
          fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
        );
    // ?v= evita que se muestre la foto anterior en caché.
    final url = '${supabase.storage.from('avatares').getPublicUrl(ruta)}'
        '?v=${DateTime.now().millisecondsSinceEpoch}';
    final json = await supabase
        .from('perfiles')
        .update({'avatar_url': url})
        .eq('id', uid)
        .select()
        .single();
    return Perfil.fromJson(json);
  }

  Future<void> cerrarSesion() => supabase.auth.signOut();
}
