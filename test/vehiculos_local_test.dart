import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:proyecto_ordinario/core/local_db.dart';
import 'package:proyecto_ordinario/features/cliente/vehiculo_model.dart';
import 'package:proyecto_ordinario/features/cliente/vehiculos_local.dart';

Vehiculo vehiculo(String id, String clienteId, {String modelo = 'Versa', int minuto = 0}) =>
    Vehiculo(
      id: id,
      clienteId: clienteId,
      marca: 'Nissan',
      modelo: modelo,
      anio: 2015,
      placas: 'ABC-123',
      creadoEn: DateTime.utc(2026, 11, 27, 10, minuto),
    );

void main() {
  final local = VehiculosLocal();

  setUpAll(() async {
    // sqflite en escritorio (pruebas) usa FFI; en el teléfono usa el plugin nativo.
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    // Carpeta propia: los archivos de prueba corren en paralelo.
    await databaseFactory.setDatabasesPath((await Directory.systemTemp.createTemp('snoop_db')).path);
    await deleteDatabase(join(await getDatabasesPath(), LocalDb.nombreArchivo));
  });

  test('guarda y lista solo los vehículos del cliente, en orden', () async {
    await local.guardar(vehiculo('v2', 'cliente-a', modelo: 'Sentra', minuto: 5));
    await local.guardar(vehiculo('v1', 'cliente-a', minuto: 1));
    await local.guardar(vehiculo('v3', 'cliente-b'));

    final lista = await local.listar('cliente-a');

    expect(lista.map((v) => v.id), ['v1', 'v2']);
    expect(lista.first.detalle, '2015 · ABC-123');
  });

  test('reemplazarTodos deja exactamente lo que viene de Supabase', () async {
    await local.reemplazarTodos('cliente-a', [vehiculo('v9', 'cliente-a')]);

    expect((await local.listar('cliente-a')).map((v) => v.id), ['v9']);
    expect((await local.listar('cliente-b')).map((v) => v.id), ['v3']);
  });

  test('eliminar borra el vehículo', () async {
    await local.eliminar('v9');

    expect(await local.listar('cliente-a'), isEmpty);
  });

  test('un vehículo nuevo no manda id ni cliente_id a Supabase', () {
    const nuevo = Vehiculo(marca: 'Kia', modelo: 'Rio', anio: 2020);

    expect(nuevo.toJson().containsKey('id'), isFalse);
    expect(nuevo.toJson().containsKey('cliente_id'), isFalse);
  });
}
