import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_ordinario/core/formato.dart';
import 'package:proyecto_ordinario/features/servicio/servicio_model.dart';

void main() {
  test('lee una fila de la RPC avisos_cercanos (sin estado, con distancia)', () {
    final aviso = Servicio.fromJson({
      'id': 's1',
      'tipo_falla': 'bateria',
      'descripcion': null,
      'vehiculo_desc': 'Nissan Versa · 2015',
      'motor_enciende': false,
      'lat': 19.43,
      'lng': -99.13,
      'creado_en': DateTime.now().toUtc().toIso8601String(),
      'distancia_m': 1534.2,
    });

    expect(aviso.estado, EstadoServicio.pendiente);
    expect(aviso.falla.nombre, 'Batería');
    expect(aviso.distanciaM, 1534.2);
    expect(aviso.expirado, isFalse);
  });

  test('un aviso pendiente de hace más de 30 min está expirado', () {
    final viejo = Servicio.fromJson({
      'id': 's2',
      'cliente_id': 'c1',
      'tipo_falla': 'llanta',
      'vehiculo_desc': 'Kia Rio',
      'motor_enciende': true,
      'lat': 19,
      'lng': -99,
      'estado': 'en_camino',
      'creado_en': DateTime.now().subtract(const Duration(minutes: 31)).toUtc().toIso8601String(),
    });

    expect(viejo.estado, EstadoServicio.enCamino);
    expect(viejo.expirado, isFalse, reason: 'solo expira si sigue pendiente');
    expect(Servicio.fromJson({...viejo.toJson(), 'estado': 'pendiente'}).expirado, isTrue);
  });

  test('el aviso nuevo solo manda las columnas que el cliente puede insertar', () {
    const aviso = NuevoAviso(
        vehiculoDesc: 'x', tipoFalla: 'otro', motorEnciende: true, lat: 1, lng: 2);

    expect(aviso.toJson().keys.toSet(), {
      'vehiculo_desc', 'tipo_falla', 'descripcion', 'motor_enciende', 'lat', 'lng'
    });
  });

  test('estados activos y desconocidos', () {
    expect(EstadoServicio.desdeValor('en_sitio').activo, isTrue);
    expect(EstadoServicio.finalizado.activo, isFalse);
    expect(TipoFalla.desdeClave('no-existe').clave, 'otro');
  });

  test('formato de distancia y tiempo', () {
    final ahora = DateTime(2026, 11, 28, 12);
    expect(formatearDistancia(850.4), '850 m');
    expect(formatearDistancia(2345), '2.3 km');
    expect(haceCuanto(ahora.subtract(const Duration(seconds: 20)), ahora: ahora), 'hace un momento');
    expect(haceCuanto(ahora.subtract(const Duration(minutes: 7)), ahora: ahora), 'hace 7 min');
    expect(haceCuanto(ahora.subtract(const Duration(hours: 3)), ahora: ahora), 'hace 3 h');
  });
}
