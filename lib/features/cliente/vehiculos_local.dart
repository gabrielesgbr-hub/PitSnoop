import 'package:sqflite/sqflite.dart';

import '../../core/local_db.dart';
import 'vehiculo_model.dart';

class VehiculosLocal {
  Future<Database> get _db => LocalDb.instancia.db;

  Future<List<Vehiculo>> listar(String clienteId) async {
    final filas = await (await _db).query(
      'vehiculos',
      where: 'cliente_id = ?',
      whereArgs: [clienteId],
      orderBy: 'creado_en',
    );
    return filas.map(Vehiculo.fromJson).toList();
  }

  /// En una sola transacción (Batch).
  Future<void> reemplazarTodos(String clienteId, List<Vehiculo> vehiculos) async {
    final batch = (await _db).batch();
    batch.delete('vehiculos', where: 'cliente_id = ?', whereArgs: [clienteId]);
    for (final vehiculo in vehiculos) {
      batch.insert('vehiculos', vehiculo.toJson());
    }
    await batch.commit(noResult: true);
  }

  Future<void> guardar(Vehiculo vehiculo) async {
    await (await _db).insert(
      'vehiculos',
      vehiculo.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> eliminar(String id) async {
    await (await _db).delete('vehiculos', where: 'id = ?', whereArgs: [id]);
  }
}
