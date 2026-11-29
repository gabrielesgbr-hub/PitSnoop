import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:proyecto_ordinario/core/local_db.dart';
import 'package:proyecto_ordinario/features/servicio/historial_local.dart';
import 'package:proyecto_ordinario/features/servicio/servicio_model.dart';

Servicio servicio(String id, int dia, EstadoServicio estado, {double? precio}) => Servicio(
      id: id,
      clienteId: 'c1',
      mecanicoId: 'm1',
      vehiculoDesc: 'Nissan Versa',
      tipoFalla: 'bateria',
      motorEnciende: false,
      lat: 19.43,
      lng: -99.13,
      estado: estado,
      precioAcordado: precio,
      creadoEn: DateTime.utc(2026, 11, dia, 10).toLocal(),
      finalizadoEn: estado == EstadoServicio.finalizado
          ? DateTime.utc(2026, 11, dia, 11).toLocal()
          : null,
    );

void main() {
  final local = HistorialLocal();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    // Carpeta propia: los archivos de prueba corren en paralelo.
    await databaseFactory.setDatabasesPath((await Directory.systemTemp.createTemp('snoop_db')).path);
    await deleteDatabase(join(await getDatabasesPath(), LocalDb.nombreArchivo));
  });

  test('guarda el historial por usuario, del más reciente al más antiguo', () async {
    await local.reemplazarTodos('c1', [
      servicio('s1', 20, EstadoServicio.cancelado),
      servicio('s2', 25, EstadoServicio.finalizado, precio: 450),
    ]);
    await local.reemplazarTodos('otro', [servicio('s9', 26, EstadoServicio.finalizado)]);

    final lista = await local.listar('c1');

    expect(lista.map((s) => s.id), ['s2', 's1']);
    expect(lista.first.precioAcordado, 450);
    expect(lista.first.estado, EstadoServicio.finalizado);
    expect(lista.first.finalizadoEn, DateTime.utc(2026, 11, 25, 11).toLocal());
  });

  test('reemplazarTodos borra lo que ya no viene de Supabase', () async {
    await local.reemplazarTodos('c1', [servicio('s3', 27, EstadoServicio.finalizado)]);

    expect((await local.listar('c1')).map((s) => s.id), ['s3']);
    expect((await local.listar('otro')).map((s) => s.id), ['s9']);
  });
}
