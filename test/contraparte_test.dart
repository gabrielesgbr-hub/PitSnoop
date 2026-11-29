import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_ordinario/features/servicio/servicio_model.dart';

void main() {
  test('mecánico: el embebido mecanicos(...) llega como objeto', () {
    final c = Contraparte.fromJson({
      'nombre': 'Juan',
      'telefono': '5512345678',
      'mecanicos': {'calificacion_prom': 4.5},
    });
    expect(c.calificacionProm, 4.5);
    expect(c.telefono, '5512345678');
  });

  test('mecánico: el embebido llega como lista', () {
    final c = Contraparte.fromJson({
      'nombre': 'Juan',
      'telefono': null,
      'mecanicos': [
        {'calificacion_prom': 3}
      ],
    });
    expect(c.calificacionProm, 3.0);
  });

  test('cliente: sin fila en mecanicos no hay calificación', () {
    expect(Contraparte.fromJson({'nombre': 'Ana', 'mecanicos': null}).calificacionProm, isNull);
    expect(Contraparte.fromJson({'nombre': 'Ana', 'mecanicos': []}).calificacionProm, isNull);
  });
}
