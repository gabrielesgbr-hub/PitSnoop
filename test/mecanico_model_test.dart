import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_ordinario/features/mecanico/mecanico_model.dart';

void main() {
  test('registroCompleto requiere INE y al menos una especialidad', () {
    final json = {
      'id': 'm1',
      'especialidades': <dynamic>['Frenos'],
      'ine_url': null,
      'disponible': false,
      'calificacion_prom': 4,
    };

    expect(Mecanico.fromJson(json).registroCompleto, isFalse);
    expect(Mecanico.fromJson({...json, 'ine_url': 'm1/ine.jpg'}).registroCompleto, isTrue);
    expect(
        Mecanico.fromJson({...json, 'ine_url': 'm1/ine.jpg', 'especialidades': <dynamic>[]})
            .registroCompleto,
        isFalse);
    expect(Mecanico.fromJson(json).calificacionProm, 4.0);
  });
}
