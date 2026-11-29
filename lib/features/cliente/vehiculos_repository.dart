import '../../core/supabase_client.dart';
import 'vehiculo_model.dart';
import 'vehiculos_local.dart';

/// Supabase es la fuente de verdad; sqflite, la copia offline.
class VehiculosRepository {
  final _local = VehiculosLocal();

  String get _clienteId => supabase.auth.currentUser!.id;

  Future<List<Vehiculo>> locales() => _local.listar(_clienteId);

  Future<List<Vehiculo>> sincronizar() async {
    final filas = await supabase.from('vehiculos').select().order('creado_en');
    final vehiculos = filas.map(Vehiculo.fromJson).toList();
    await _local.reemplazarTodos(_clienteId, vehiculos);
    return vehiculos;
  }

  /// Requiere internet.
  Future<Vehiculo> agregar(Vehiculo nuevo) async {
    final json =
        await supabase.from('vehiculos').insert(nuevo.toJson()).select().single();
    final guardado = Vehiculo.fromJson(json);
    await _local.guardar(guardado);
    return guardado;
  }

  Future<void> eliminar(String id) async {
    await supabase.from('vehiculos').delete().eq('id', id);
    await _local.eliminar(id);
  }
}
