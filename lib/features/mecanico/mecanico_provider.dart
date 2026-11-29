import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'mecanico_model.dart';
import 'mecanico_repository.dart';

class MecanicoProvider extends ChangeNotifier {
  final _repo = MecanicoRepository();

  Mecanico? _mecanico;
  bool _cargando = false;
  String? _error;

  Mecanico? get mecanico => _mecanico;
  bool get cargando => _cargando;
  String? get error => _error;

  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    _mecanico = null; // no mostrar datos de otra sesión
    notifyListeners();
    try {
      _mecanico = await _repo.obtener();
    } catch (_) {
      _error = 'No se pudo cargar tu perfil. Revisa tu conexión a internet.';
    }
    _cargando = false;
    notifyListeners();
  }

  Future<void> cambiarDisponible(bool disponible) async {
    _mecanico = await _repo.cambiarDisponible(disponible);
    notifyListeners();
  }

  Future<void> guardarRegistro({
    required List<String> especialidades,
    File? fotoIne,
  }) async {
    final rutaIne = fotoIne == null ? null : await _repo.subirIne(fotoIne);
    _mecanico = await _repo.guardar(especialidades: especialidades, ineUrl: rutaIne);
    notifyListeners();
    if (fotoIne != null && await fotoIne.exists()) await fotoIne.delete();
  }
}
