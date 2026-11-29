import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:proyecto_ordinario/core/local_db.dart';

void main() {
  test('un teléfono con la base v1 conserva sus vehículos y recibe historial_cache', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    // Carpeta propia: los archivos de prueba corren en paralelo.
    await databaseFactory.setDatabasesPath((await Directory.systemTemp.createTemp('snoop_db')).path);
    final ruta = join(await getDatabasesPath(), LocalDb.nombreArchivo);
    await deleteDatabase(ruta);

    // Base como la dejaba la versión 1 de la app.
    final v1 = await openDatabase(ruta, version: 1, onCreate: (db, _) async {
      await db.execute('CREATE TABLE vehiculos (id TEXT PRIMARY KEY, cliente_id TEXT NOT NULL, '
          'marca TEXT NOT NULL, modelo TEXT NOT NULL, anio INTEGER, placas TEXT, '
          'color TEXT, creado_en TEXT)');
      await db.insert('vehiculos', {'id': 'v1', 'cliente_id': 'c1', 'marca': 'Kia', 'modelo': 'Rio'});
    });
    await v1.close();

    final db = await LocalDb.instancia.db;

    expect(await db.getVersion(), 2);
    expect(await db.query('vehiculos'), hasLength(1));
    final tablas = await db.query('sqlite_master', where: "type = 'table' AND name = 'historial_cache'");
    expect(tablas, hasLength(1));
  });
}
