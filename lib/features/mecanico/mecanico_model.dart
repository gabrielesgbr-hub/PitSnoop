class Mecanico {
  final String id;
  final List<String> especialidades;

  /// Ruta en el bucket privado `ine` (no es URL pública).
  final String? ineUrl;
  final bool disponible;
  final double calificacionProm;

  const Mecanico({
    required this.id,
    required this.especialidades,
    this.ineUrl,
    this.disponible = false,
    this.calificacionProm = 0,
  });

  /// Sin INE no puede ponerse disponible.
  bool get registroCompleto => ineUrl != null && especialidades.isNotEmpty;

  factory Mecanico.fromJson(Map<String, dynamic> json) => Mecanico(
        id: json['id'] as String,
        especialidades: (json['especialidades'] as List).cast<String>(),
        ineUrl: json['ine_url'] as String?,
        disponible: json['disponible'] as bool,
        calificacionProm: (json['calificacion_prom'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'especialidades': especialidades,
        'ine_url': ineUrl,
        'disponible': disponible,
        'calificacion_prom': calificacionProm,
      };
}

const especialidadesMecanico = [
  'Mecánica general',
  'Sistema eléctrico',
  'Batería',
  'Llantas',
  'Frenos',
  'Motor',
];
