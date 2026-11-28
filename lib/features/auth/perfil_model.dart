enum Rol { cliente, mecanico }

/// Fila de la tabla `perfiles`.
class Perfil {
  final String id;
  final Rol rol;
  final String nombre;
  final String? telefono;
  final DateTime? fechaNacimiento;
  final String? avatarUrl;

  const Perfil({
    required this.id,
    required this.rol,
    required this.nombre,
    this.telefono,
    this.fechaNacimiento,
    this.avatarUrl,
  });

  factory Perfil.fromJson(Map<String, dynamic> json) {
    final fecha = json['fecha_nacimiento'] as String?;
    return Perfil(
      id: json['id'] as String,
      rol: Rol.values.byName(json['rol'] as String),
      nombre: json['nombre'] as String,
      telefono: json['telefono'] as String?,
      fechaNacimiento: fecha == null ? null : DateTime.parse(fecha),
      avatarUrl: json['avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'rol': rol.name,
        'nombre': nombre,
        'telefono': telefono,
        'fecha_nacimiento': fechaNacimiento == null ? null : fechaIso(fechaNacimiento!),
        'avatar_url': avatarUrl,
      };
}

/// Fecha en formato `AAAA-MM-DD` (tipo `date` de PostgreSQL).
String fechaIso(DateTime fecha) => fecha.toIso8601String().substring(0, 10);
