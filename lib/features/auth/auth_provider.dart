import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/prefs.dart';
import '../../core/supabase_client.dart';
import 'auth_repository.dart';
import 'perfil_model.dart';

class AuthProvider extends ChangeNotifier {
  final _repo = AuthRepository();

  Perfil? _perfil;
  bool _cargando = false;
  String? _error;

  Perfil? get perfil => _perfil;
  bool get cargando => _cargando;
  String? get error => _error;
  bool get haySesion => supabase.auth.currentSession != null;
  String? get email => supabase.auth.currentUser?.email;

  /// También guarda el rol en el teléfono.
  Future<void> cargarPerfil() async {
    _perfil = await _repo.obtenerPerfil();
    await Prefs.guardarRol(_perfil!.rol.name);
    notifyListeners();
  }

  Future<bool> iniciarSesion(String email, String password) => _ejecutar(() async {
        await _repo.iniciarSesion(email, password);
        await cargarPerfil();
      });

  /// Si Supabase pide confirmar el correo, termina sin sesión (perfil null).
  Future<bool> registrar({
    required String email,
    required String password,
    required String nombre,
    required Rol rol,
    required DateTime fechaNacimiento,
    String? telefono,
  }) =>
      _ejecutar(() async {
        final conSesion = await _repo.registrar(
          email: email,
          password: password,
          nombre: nombre,
          rol: rol,
          fechaNacimiento: fechaNacimiento,
          telefono: telefono,
        );
        if (conSesion) await cargarPerfil();
      });

  Future<void> cambiarAvatar(File foto) async {
    _perfil = await _repo.subirAvatar(foto);
    notifyListeners();
    if (await foto.exists()) await foto.delete();
  }

  Future<void> cerrarSesion() async {
    await _repo.cerrarSesion();
    await Prefs.borrarRol();
    _perfil = null;
    notifyListeners();
  }

  /// Muestra la carga y traduce los errores a español.
  Future<bool> _ejecutar(Future<void> Function() accion) async {
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      await accion();
      return true;
    } on AuthException catch (e) {
      _error = _mensajeAuth(e);
      return false;
    } catch (_) {
      _error = 'No se pudo conectar. Revisa tu conexión a internet.';
      return false;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  String _mensajeAuth(AuthException e) => switch (e.code) {
        'invalid_credentials' => 'Correo o contraseña incorrectos.',
        'user_already_exists' => 'Ya existe una cuenta con ese correo.',
        'email_not_confirmed' => 'Confirma tu correo antes de iniciar sesión.',
        'weak_password' => 'La contraseña es muy débil.',
        _ => e.message,
      };
}
