import '../servicio/calificacion_model.dart';

class PerfilMecanico {
  final String nombre;
  final String? avatarUrl;
  final List<String> especialidades;
  final double calificacionProm;
  final List<Calificacion> resenas;

  const PerfilMecanico({
    required this.nombre,
    this.avatarUrl,
    required this.especialidades,
    required this.calificacionProm,
    required this.resenas,
  });

  factory PerfilMecanico.fromJson(Map<String, dynamic> json, List<Calificacion> resenas) {
    var mecanico = json['mecanicos'];
    if (mecanico is List) mecanico = mecanico.first;
    final datos = mecanico as Map<String, dynamic>;
    return PerfilMecanico(
      nombre: json['nombre'] as String,
      avatarUrl: json['avatar_url'] as String?,
      especialidades: (datos['especialidades'] as List).cast<String>(),
      calificacionProm: (datos['calificacion_prom'] as num).toDouble(),
      resenas: resenas,
    );
  }
}
