import 'dart:async';

import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/location_service.dart';
import '../../core/prefs.dart';
import '../servicio/servicio_model.dart';
import '../servicio/servicio_repository.dart';
import 'mecanico_repository.dart';

/// Avisos cercanos. Se refrescan con Realtime y cada minuto
/// (para quitar los que otro aceptó o que expiraron).
class AvisosProvider extends ChangeNotifier {
  final _servicios = ServicioRepository();
  final _mecanicos = MecanicoRepository();

  static const radiosKm = [5, 10, 20, 50];

  List<Servicio> _avisos = [];
  int _radioKm = Prefs.radioPorDefectoKm;
  bool _activo = false;
  bool _cargando = false;
  String? _error;
  double? _lat;
  double? _lng;
  RealtimeChannel? _canal;
  Timer? _temporizador;

  List<Servicio> get avisos => _avisos;
  int get radioKm => _radioKm;
  bool get cargando => _cargando;
  String? get error => _error;

  LatLng? get miUbicacion => _lat == null ? null : LatLng(_lat!, _lng!);

  Future<void> iniciar() async {
    if (_activo) return;
    _activo = true;
    _radioKm = await Prefs.leerRadioKm();
    await actualizar(conUbicacion: true);
    _canal = _servicios.escucharAvisosNuevos(() => actualizar(avisarNuevos: true));
    _temporizador = Timer.periodic(const Duration(minutes: 1), (_) => actualizar());
  }

  /// notificar: false para llamarlo desde dispose().
  void detener({bool notificar = true}) {
    _limpiar();
    if (notificar) notifyListeners();
  }

  void _limpiar() {
    _activo = false;
    _temporizador?.cancel();
    _temporizador = null;
    if (_canal != null) _servicios.dejarDeEscuchar(_canal!);
    _canal = null;
    _avisos = [];
    _error = null;
  }

  Future<void> cambiarRadio(int km) async {
    _radioKm = km;
    await Prefs.guardarRadioKm(km);
    await actualizar();
  }

  Future<void> actualizar({bool conUbicacion = false, bool avisarNuevos = false}) async {
    if (!_activo) return;
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      if (conUbicacion || _lat == null) {
        final posicion = await LocationService.obtenerActual();
        _lat = posicion.latitude;
        _lng = posicion.longitude;
        await _mecanicos.actualizarUbicacion(_lat!, _lng!);
      }
      final anteriores = _avisos.map((a) => a.id).toSet();
      _avisos = await _servicios.avisosCercanos(_lat!, _lng!, _radioKm);
      if (avisarNuevos && _avisos.any((a) => !anteriores.contains(a.id))) {
        HapticFeedback.vibrate();
      }
    } on UbicacionException catch (e) {
      _error = e.mensaje;
    } catch (_) {
      _error = 'No se pudieron cargar los avisos. Revisa tu conexión a internet.';
    }
    _cargando = false;
    if (_activo) notifyListeners();
  }

  @override
  void dispose() {
    _limpiar();
    super.dispose();
  }
}
