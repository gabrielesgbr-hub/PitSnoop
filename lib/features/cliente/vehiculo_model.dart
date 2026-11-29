/// Mismo formato en Supabase y en sqflite.
class Vehiculo {
  final String? id;
  final String? clienteId;
  final String marca;
  final String modelo;
  final int? anio;
  final String? placas;
  final String? color;
  final DateTime? creadoEn;

  const Vehiculo({
    this.id,
    this.clienteId,
    required this.marca,
    required this.modelo,
    this.anio,
    this.placas,
    this.color,
    this.creadoEn,
  });

  String get nombre => '$marca $modelo';

  /// Ej. "2015 · ABC-123 · Rojo".
  String get detalle => [
        if (anio != null) '$anio',
        ?placas,
        ?color,
      ].join(' · ');

  factory Vehiculo.fromJson(Map<String, dynamic> json) {
    final creadoEn = json['creado_en'] as String?;
    return Vehiculo(
      id: json['id'] as String?,
      clienteId: json['cliente_id'] as String?,
      marca: json['marca'] as String,
      modelo: json['modelo'] as String,
      anio: json['anio'] as int?,
      placas: json['placas'] as String?,
      color: json['color'] as String?,
      creadoEn: creadoEn == null ? null : DateTime.parse(creadoEn),
    );
  }

  /// Sin id ni cliente_id si aún no existen (los asigna Supabase).
  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        if (clienteId != null) 'cliente_id': clienteId,
        'marca': marca,
        'modelo': modelo,
        'anio': anio,
        'placas': placas,
        'color': color,
        if (creadoEn != null) 'creado_en': creadoEn!.toIso8601String(),
      };
}

const marcaOtra = 'Otra';

/// Solo marcas con logo.
const marcasAutos = [
  'Acura', 'Audi', 'BMW', 'Cadillac', 'Chevrolet', 'Chrysler', 'Fiat', //
  'Ford', 'Honda', 'Hyundai', 'Infiniti', 'Jeep', 'Kia', 'Mazda', 'MG',
  'Mini', 'Mitsubishi', 'Nissan', 'Peugeot', 'Porsche', 'RAM', 'Renault',
  'SEAT', 'Subaru', 'Suzuki', 'Tesla', 'Toyota', 'Volkswagen', 'Volvo',
  marcaOtra,
];

const marcasMotos = [
  'BMW', 'Ducati', 'Honda', 'KTM', 'Suzuki', 'Yamaha', marcaOtra, //
];
