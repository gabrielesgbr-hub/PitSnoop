import 'package:material_ui/material_ui.dart';

import 'vehiculo_model.dart';
import 'vehiculos_repository.dart';

class VehiculosProvider extends ChangeNotifier {
  final _repo = VehiculosRepository();

  List<Vehiculo> _vehiculos = [];
  bool _cargando = false;
  bool _sinConexion = false;

  List<Vehiculo> get vehiculos => _vehiculos;
  bool get cargando => _cargando;

  /// true si la lista viene solo del teléfono.
  bool get sinConexion => _sinConexion;

  /// Primero lo local, luego sincroniza con Supabase.
  Future<void> cargar() async {
    _cargando = true;
    _vehiculos = await _repo.locales();
    notifyListeners();
    try {
      _vehiculos = await _repo.sincronizar();
      _sinConexion = false;
    } catch (_) {
      _sinConexion = true;
    }
    _cargando = false;
    notifyListeners();
  }

  Future<Vehiculo> agregar(Vehiculo nuevo) async {
    final guardado = await _repo.agregar(nuevo);
    _vehiculos = [..._vehiculos, guardado];
    notifyListeners();
    return guardado;
  }

  Future<void> eliminar(Vehiculo vehiculo) async {
    await _repo.eliminar(vehiculo.id!);
    _vehiculos = _vehiculos.where((v) => v.id != vehiculo.id).toList();
    notifyListeners();
  }
}
