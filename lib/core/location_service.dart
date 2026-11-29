import 'package:geolocator/geolocator.dart';

class UbicacionException implements Exception {
  const UbicacionException(this.mensaje);
  final String mensaje;

  @override
  String toString() => mensaje;
}

abstract final class LocationService {
  static Future<Position> obtenerActual() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const UbicacionException('Activa la ubicación (GPS) de tu teléfono.');
    }
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied) {
      throw const UbicacionException('Necesitamos tu ubicación para continuar.');
    }
    if (permiso == LocationPermission.deniedForever) {
      throw const UbicacionException(
          'El permiso de ubicación está bloqueado. Actívalo en los ajustes del teléfono.');
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } catch (_) {
      throw const UbicacionException('No se pudo obtener tu ubicación. Intenta de nuevo.');
    }
  }
}
