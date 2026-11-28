import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_ordinario/features/auth/perfil_model.dart';

void main() {
  test('Perfil.fromJson / toJson conservan los datos', () {
    final json = {
      'id': 'abc',
      'rol': 'mecanico',
      'nombre': 'Juan',
      'telefono': '5512345678',
      'fecha_nacimiento': '1990-05-04',
      'avatar_url': null,
    };

    final perfil = Perfil.fromJson(json);

    expect(perfil.rol, Rol.mecanico);
    expect(perfil.fechaNacimiento, DateTime(1990, 5, 4));
    expect(perfil.toJson(), json);
  });
}
