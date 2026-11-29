import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/local_db.dart';
import 'servicio_model.dart';

class HistorialLocal {
  Future<Database> get _db => LocalDb.instancia.db;

  Future<List<Servicio>> listar(String usuarioId) async {
    final filas = await (await _db).query(
      'historial_cache',
      where: 'usuario_id = ?',
      whereArgs: [usuarioId],
      orderBy: 'creado_en DESC',
    );
    return filas
        .map((f) => Servicio.fromJson(jsonDecode(f['datos'] as String) as Map<String, dynamic>))
        .toList();
  }

  /// En una sola transacción (Batch).
  Future<void> reemplazarTodos(String usuarioId, List<Servicio> servicios) async {
    final batch = (await _db).batch();
    batch.delete('historial_cache', where: 'usuario_id = ?', whereArgs: [usuarioId]);
    for (final servicio in servicios) {
      final json = servicio.toJson();
      batch.insert('historial_cache', {
        'id': servicio.id,
        'usuario_id': usuarioId,
        'creado_en': json['creado_en'],
        'datos': jsonEncode(json),
      });
    }
    await batch.commit(noResult: true);
  }
}
