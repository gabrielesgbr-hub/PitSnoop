import 'package:material_ui/material_ui.dart';

/// `valor` = texto del enum en PostgreSQL.
enum EstadoServicio {
  pendiente('pendiente', 'Buscando mecánico'),
  aceptado('aceptado', 'Mecánico asignado'),
  enCamino('en_camino', 'Mecánico en camino'),
  enSitio('en_sitio', 'El mecánico llegó'),
  finalizado('finalizado', 'Finalizado'),
  cancelado('cancelado', 'Cancelado');

  const EstadoServicio(this.valor, this.texto);
  final String valor;
  final String texto;

  static EstadoServicio desdeValor(String valor) =>
      values.firstWhere((e) => e.valor == valor);

  bool get activo => this == pendiente || this == aceptado || this == enCamino || this == enSitio;
}

/// Regla: un aviso pendiente por más de 30 min expira.
const tiempoExpiracionAviso = Duration(minutes: 30);

/// También sirve para las filas de la RPC `avisos_cercanos`.
class Servicio {
  final String id;
  final String? clienteId;
  final String? mecanicoId;
  final String vehiculoDesc;
  final String tipoFalla;
  final String? descripcion;
  final bool motorEnciende;
  final double lat;
  final double lng;
  final double? mecanicoLat;
  final double? mecanicoLng;
  final EstadoServicio estado;
  final double? precioAcordado;
  final DateTime creadoEn;
  final DateTime? aceptadoEn;
  final DateTime? finalizadoEn;

  final double? distanciaM;

  const Servicio({
    required this.id,
    this.clienteId,
    this.mecanicoId,
    required this.vehiculoDesc,
    required this.tipoFalla,
    this.descripcion,
    required this.motorEnciende,
    required this.lat,
    required this.lng,
    this.mecanicoLat,
    this.mecanicoLng,
    required this.estado,
    this.precioAcordado,
    required this.creadoEn,
    this.aceptadoEn,
    this.finalizadoEn,
    this.distanciaM,
  });

  bool get expirado =>
      estado == EstadoServicio.pendiente &&
      DateTime.now().difference(creadoEn) > tiempoExpiracionAviso;

  TipoFalla get falla => TipoFalla.desdeClave(tipoFalla);

  static DateTime? _fecha(Object? valor) =>
      valor == null ? null : DateTime.parse(valor as String).toLocal();

  factory Servicio.fromJson(Map<String, dynamic> json) => Servicio(
        id: json['id'] as String,
        clienteId: json['cliente_id'] as String?,
        mecanicoId: json['mecanico_id'] as String?,
        vehiculoDesc: json['vehiculo_desc'] as String,
        tipoFalla: json['tipo_falla'] as String,
        descripcion: json['descripcion'] as String?,
        motorEnciende: json['motor_enciende'] as bool,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        mecanicoLat: (json['mecanico_lat'] as num?)?.toDouble(),
        mecanicoLng: (json['mecanico_lng'] as num?)?.toDouble(),
        // La RPC no trae estado: todos son pendientes.
        estado: json['estado'] == null
            ? EstadoServicio.pendiente
            : EstadoServicio.desdeValor(json['estado'] as String),
        precioAcordado: (json['precio_acordado'] as num?)?.toDouble(),
        creadoEn: _fecha(json['creado_en'])!,
        aceptadoEn: _fecha(json['aceptado_en']),
        finalizadoEn: _fecha(json['finalizado_en']),
        distanciaM: (json['distancia_m'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'cliente_id': clienteId,
        'mecanico_id': mecanicoId,
        'vehiculo_desc': vehiculoDesc,
        'tipo_falla': tipoFalla,
        'descripcion': descripcion,
        'motor_enciende': motorEnciende,
        'lat': lat,
        'lng': lng,
        'mecanico_lat': mecanicoLat,
        'mecanico_lng': mecanicoLng,
        'estado': estado.valor,
        'precio_acordado': precioAcordado,
        'creado_en': creadoEn.toUtc().toIso8601String(),
        'aceptado_en': aceptadoEn?.toUtc().toIso8601String(),
        'finalizado_en': finalizadoEn?.toUtc().toIso8601String(),
      };
}

/// Lo demás lo pone la BD.
class NuevoAviso {
  final String vehiculoDesc;
  final String tipoFalla;
  final String? descripcion;
  final bool motorEnciende;
  final double lat;
  final double lng;

  const NuevoAviso({
    required this.vehiculoDesc,
    required this.tipoFalla,
    this.descripcion,
    required this.motorEnciende,
    required this.lat,
    required this.lng,
  });

  Map<String, dynamic> toJson() => {
        'vehiculo_desc': vehiculoDesc,
        'tipo_falla': tipoFalla,
        'descripcion': descripcion,
        'motor_enciende': motorEnciende,
        'lat': lat,
        'lng': lng,
      };
}

/// Visible solo si comparten un servicio (RLS).
class Contraparte {
  final String nombre;
  final String? telefono;
  final String? avatarUrl;

  final double? calificacionProm;

  const Contraparte({
    required this.nombre,
    this.telefono,
    this.avatarUrl,
    this.calificacionProm,
  });

  factory Contraparte.fromJson(Map<String, dynamic> json) {
    var mecanico = json['mecanicos'];
    if (mecanico is List) mecanico = mecanico.isEmpty ? null : mecanico.first;
    return Contraparte(
      nombre: json['nombre'] as String,
      telefono: json['telefono'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      calificacionProm: mecanico == null
          ? null
          : ((mecanico as Map<String, dynamic>)['calificacion_prom'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'nombre': nombre,
        'telefono': telefono,
        'avatar_url': avatarUrl,
        if (calificacionProm != null) 'mecanicos': {'calificacion_prom': calificacionProm},
      };
}

/// `clave` = valor guardado en la BD.
class TipoFalla {
  const TipoFalla(this.clave, this.nombre, this.icono);
  final String clave;
  final String nombre;
  final IconData icono;

  static const todos = [
    TipoFalla('bateria', 'Batería', Icons.battery_alert_outlined),
    TipoFalla('llanta', 'Llanta ponchada', Icons.tire_repair_outlined),
    TipoFalla('no_arranca', 'No arranca', Icons.key_off_outlined),
    TipoFalla('sobrecalentamiento', 'Se calienta', Icons.thermostat_outlined),
    TipoFalla('frenos', 'Frenos', Icons.do_not_step_outlined),
    TipoFalla('electrico', 'Eléctrico', Icons.electrical_services_outlined),
    TipoFalla('gasolina', 'Sin gasolina', Icons.local_gas_station_outlined),
    TipoFalla('choque', 'Choque', Icons.car_crash_outlined),
    TipoFalla('otro', 'Otro', Icons.build_outlined),
  ];

  static TipoFalla desdeClave(String clave) =>
      todos.firstWhere((t) => t.clave == clave, orElse: () => todos.last);
}
