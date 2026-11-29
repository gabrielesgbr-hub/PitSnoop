/// `autor_id` lo pone la BD (auth.uid()).
class Calificacion {
  final String servicioId;
  final String destinatarioId;
  final int estrellas;
  final String? comentario;
  final DateTime? creadoEn;

  const Calificacion({
    required this.servicioId,
    required this.destinatarioId,
    required this.estrellas,
    this.comentario,
    this.creadoEn,
  });

  factory Calificacion.fromJson(Map<String, dynamic> json) {
    final creadoEn = json['creado_en'] as String?;
    return Calificacion(
      servicioId: json['servicio_id'] as String,
      destinatarioId: json['destinatario_id'] as String,
      estrellas: json['estrellas'] as int,
      comentario: json['comentario'] as String?,
      creadoEn: creadoEn == null ? null : DateTime.parse(creadoEn).toLocal(),
    );
  }

  /// Solo columnas insertables.
  Map<String, dynamic> toJson() => {
        'servicio_id': servicioId,
        'destinatario_id': destinatarioId,
        'estrellas': estrellas,
        'comentario': comentario,
      };
}
