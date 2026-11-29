import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/location_service.dart';
import '../auth/perfil_model.dart';
import 'servicio_model.dart';
import 'servicio_repository.dart';

/// Servicio activo (cliente o mecánico) en vivo con Realtime; vibra al cambiar de estado.
class ServicioProvider extends ChangeNotifier {
  final _repo = ServicioRepository();

  Servicio? _activo;
  Servicio? _terminado;
  StreamSubscription<Servicio?>? _suscripcion;
  StreamSubscription<Position>? _gps;
  LatLng? _miPosicion;

  Servicio? get activo => _activo;

  /// Último servicio que dejó de estar activo.
  Servicio? get terminado => _terminado;

  LatLng? get miPosicion => _miPosicion;

  Future<void> cargarActivo(Rol rol) async {
    try {
      _escuchar(await _repo.activo(rol));
    } catch (_) {
      // Sin conexión: se conserva lo que había.
    }
  }

  /// Regresa cuántas fotos no se subieron.
  Future<int> crearAviso(NuevoAviso aviso, List<File> fotos) async {
    final (servicio, fallidas) = await _repo.crear(aviso, fotos);
    _escuchar(servicio);
    return fallidas;
  }

  /// false si otro mecánico lo aceptó antes.
  Future<bool> aceptar(Servicio aviso) async {
    final gano = await _repo.aceptar(aviso.id);
    if (gano) _escuchar(await _repo.obtener(aviso.id));
    return gano;
  }

  Future<void> avanzar(EstadoServicio estado) async {
    final activo = _activo;
    if (activo == null) return;
    _activo = await _repo.cambiarEstado(activo.id, estado);
    notifyListeners();
  }

  /// Regresa el servicio finalizado (para calificar).
  Future<Servicio> finalizar(double precio) async {
    final finalizado = await _repo.cambiarEstado(
        _activo!.id, EstadoServicio.finalizado, precio: precio);
    detenerEnvioUbicacion();
    _escuchar(null);
    _terminado = null;
    return finalizado;
  }

  /// Regresa el servicio finalizado una sola vez (para abrir calificar).
  Servicio? tomarFinalizado() {
    final terminado = _terminado;
    if (terminado?.estado != EstadoServicio.finalizado) return null;
    _terminado = null;
    return terminado;
  }

  Future<void> cancelar() async {
    final activo = _activo;
    if (activo == null) return;
    await _repo.cancelar(activo.id);
    _escuchar(null);
  }

  /// Comparte la posición ahora y cada ~15 m.
  Future<void> iniciarEnvioUbicacion() async {
    _publicarPosicion(await LocationService.obtenerActual());
    _gps ??= Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
      ),
    ).listen(_publicarPosicion, onError: (_) {});
  }

  void _publicarPosicion(Position posicion) {
    _miPosicion = LatLng(posicion.latitude, posicion.longitude);
    notifyListeners();
    final activo = _activo;
    if (activo == null) return;
    _repo
        .actualizarUbicacionMecanico(activo.id, posicion.latitude, posicion.longitude)
        .catchError((_) {}); // sin señal: va con la siguiente
  }

  void detenerEnvioUbicacion() {
    _gps?.cancel();
    _gps = null;
  }

  void _escuchar(Servicio? servicio) {
    _suscripcion?.cancel();
    _suscripcion = null;
    _activo = servicio;
    if (servicio != null) _terminado = null;
    notifyListeners();
    if (servicio == null) return;
    _suscripcion = _repo.escuchar(servicio.id).listen((actualizado) {
      if (actualizado == null) return;
      if (actualizado.estado != _activo?.estado) HapticFeedback.vibrate();
      if (actualizado.estado.activo) {
        _activo = actualizado;
      } else {
        _activo = null;
        _terminado = actualizado;
        _suscripcion?.cancel();
        _suscripcion = null;
        detenerEnvioUbicacion();
      }
      notifyListeners();
    }, onError: (_) {});
  }

  void limpiar() {
    detenerEnvioUbicacion();
    _suscripcion?.cancel();
    _suscripcion = null;
    _activo = null;
    _terminado = null;
    _miPosicion = null;
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    _gps?.cancel();
    super.dispose();
  }
}
