import 'package:material_ui/material_ui.dart';

import '../auth/perfil_model.dart';
import 'servicio_model.dart';
import 'servicio_repository.dart';

/// Primero lo local, luego sincroniza con Supabase.
class HistorialProvider extends ChangeNotifier {
  final _repo = ServicioRepository();

  List<Servicio> _servicios = [];
  Set<String> _calificados = {};
  bool _cargando = false;
  bool _sinConexion = false;

  List<Servicio> get servicios => _servicios;
  bool get cargando => _cargando;
  bool get sinConexion => _sinConexion;

  bool puedeCalificar(Servicio servicio) =>
      !_sinConexion &&
      servicio.estado == EstadoServicio.finalizado &&
      !_calificados.contains(servicio.id);

  Future<void> cargar(Rol rol) async {
    _cargando = true;
    _servicios = await _repo.historialLocal();
    notifyListeners();
    try {
      final (servicios, calificados) =
          await (_repo.historial(rol), _repo.serviciosCalificados()).wait;
      _servicios = servicios;
      _calificados = calificados;
      _sinConexion = false;
    } catch (_) {
      _sinConexion = true;
    }
    _cargando = false;
    notifyListeners();
  }
}
