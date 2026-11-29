import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_ordinario/features/mecanico/perfil_mecanico_model.dart';
import 'package:proyecto_ordinario/features/servicio/calificacion_model.dart';
import 'package:proyecto_ordinario/features/servicio/servicio_model.dart';

void main() {
  test('lee una reseña con fecha y solo manda columnas insertables', () {
    final resena = Calificacion.fromJson({
      'id': 'x',
      'servicio_id': 's1',
      'autor_id': 'c1',
      'destinatario_id': 'm1',
      'estrellas': 4,
      'comentario': 'Muy rápido',
      'creado_en': '2026-11-28T10:00:00+00:00',
    });

    expect(resena.creadoEn, DateTime.utc(2026, 11, 28, 10).toLocal());
    expect(resena.toJson().keys.toSet(),
        {'servicio_id', 'destinatario_id', 'estrellas', 'comentario'});
  });

  test('perfil del mecánico con el embebido mecanicos(...) como objeto o lista', () {
    final json = {
      'nombre': 'Juan',
      'avatar_url': 'https://x/avatar.jpg?v=1',
      'mecanicos': {'especialidades': ['Frenos', 'Batería'], 'calificacion_prom': 4.5},
    };
    final perfil = PerfilMecanico.fromJson(json, const []);
    expect(perfil.especialidades, ['Frenos', 'Batería']);
    expect(perfil.calificacionProm, 4.5);
    expect(perfil.avatarUrl, contains('avatar.jpg'));

    final comoLista = PerfilMecanico.fromJson(
        {...json, 'mecanicos': [json['mecanicos']]}, const []);
    expect(comoLista.calificacionProm, 4.5);
  });

  test('la contraparte trae su foto', () {
    expect(Contraparte.fromJson({'nombre': 'Ana', 'avatar_url': 'u'}).avatarUrl, 'u');
  });
}
