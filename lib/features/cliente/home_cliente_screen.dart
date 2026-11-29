import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../app/routes.dart';
import '../../core/formato.dart';
import '../../core/location_service.dart';
import '../../core/widgets/logo_texto.dart';
import '../../core/widgets/mapa.dart';
import '../../core/widgets/menu_lateral.dart';
import '../auth/perfil_model.dart';
import '../servicio/servicio_model.dart';
import '../servicio/servicio_provider.dart';

class HomeClienteScreen extends StatefulWidget {
  const HomeClienteScreen({super.key});

  @override
  State<HomeClienteScreen> createState() => _HomeClienteScreenState();
}

class _HomeClienteScreenState extends State<HomeClienteScreen> {
  /// Mientras llega el GPS (Zócalo, CDMX).
  static const _centroInicial = LatLng(19.4326, -99.1332);

  /// Umbral de golpe en m/s² (sin gravedad). Ajustable para la demo.
  static const umbralChoque = 25.0;

  final _mapa = MapController();
  bool _mapaListo = false;
  LatLng? _miUbicacion;
  StreamSubscription<UserAccelerometerEvent>? _acelerometro;
  DateTime? _ultimaAlertaChoque;
  bool _preguntandoChoque = false;

  @override
  void initState() {
    super.initState();
    _acelerometro = userAccelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .listen(_alMoverse, onError: (_) {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ServicioProvider>().cargarActivo(Rol.cliente);
      _ubicar();
    });
  }

  @override
  void dispose() {
    _acelerometro?.cancel();
    super.dispose();
  }

  void _alMoverse(UserAccelerometerEvent e) {
    final magnitud = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
    if (magnitud < umbralChoque || _preguntandoChoque) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final activo = context.read<ServicioProvider>().activo;
    if (activo != null && !activo.expirado) return;
    final ahora = DateTime.now();
    if (_ultimaAlertaChoque != null &&
        ahora.difference(_ultimaAlertaChoque!) < const Duration(seconds: 30)) {
      return;
    }
    _ultimaAlertaChoque = ahora;
    _preguntarPorChoque();
  }

  Future<void> _preguntarPorChoque() async {
    _preguntandoChoque = true;
    HapticFeedback.vibrate();
    final colores = Theme.of(context).colorScheme;
    final pedir = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.car_crash, color: colores.tertiary, size: 40),
        title: const Text('¿Tuviste un percance?'),
        content: const Text('Detectamos un movimiento brusco en tu teléfono.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Estoy bien'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colores.tertiary,
              foregroundColor: colores.onTertiary,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Pedir ayuda'),
          ),
        ],
      ),
    );
    _preguntandoChoque = false;
    if (pedir == true && mounted) _pedirAyuda(tipoFalla: 'choque');
  }

  void _calificarSiTermino() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final finalizado = context.read<ServicioProvider>().tomarFinalizado();
    if (finalizado != null) {
      Navigator.pushNamed(context, Rutas.calificar, arguments: finalizado);
    }
  }

  Future<void> _ubicar() async {
    try {
      final posicion = await LocationService.obtenerActual();
      if (!mounted) return;
      setState(() => _miUbicacion = LatLng(posicion.latitude, posicion.longitude));
      if (_mapaListo) _mapa.move(_miUbicacion!, 16);
    } on UbicacionException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
    }
  }

  Future<void> _pedirAyuda({String? tipoFalla}) async {
    final fotosFallidas =
        await Navigator.pushNamed(context, Rutas.nuevoAviso, arguments: tipoFalla) as int?;
    if (fotosFallidas == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(fotosFallidas == 0
          ? 'Aviso enviado. Te avisaremos cuando un mecánico lo acepte.'
          : 'Aviso enviado, pero $fotosFallidas foto(s) no se pudieron subir.'),
    ));
  }

  Future<void> _cancelar() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar aviso'),
        content: const Text('¿Seguro que ya no necesitas ayuda?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
    try {
      await context.read<ServicioProvider>().cancelar();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No se pudo cancelar. Revisa tu conexión a internet.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final servicios = context.watch<ServicioProvider>();
    final activo = servicios.activo;
    if (servicios.terminado?.estado == EstadoServicio.finalizado) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _calificarSiTermino());
    }
    // Regla: un servicio activo a la vez (el expirado no cuenta).
    final puedePedirAyuda = activo == null || activo.expirado;
    final colores = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const LogoTexto()),
      drawer: const MenuLateral(rol: Rol.cliente),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapa,
            options: MapOptions(
              initialCenter: _miUbicacion ?? _centroInicial,
              initialZoom: 14,
              onMapReady: () {
                _mapaListo = true;
                if (_miUbicacion != null) _mapa.move(_miUbicacion!, 16);
              },
            ),
            children: [
              const CapaMapa(),
              if (_miUbicacion != null)
                MarkerLayer(markers: [
                  Marker(
                    point: _miUbicacion!,
                    width: 28,
                    height: 28,
                    child: Container(
                      decoration: BoxDecoration(
                        color: colores.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: colores.surface, width: 3),
                      ),
                    ),
                  ),
                ]),
              const AtribucionMapa(),
            ],
          ),
          if (activo != null)
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: _TarjetaAvisoActivo(servicio: activo, alCancelar: _cancelar),
            ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 40,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FloatingActionButton.small(
                  heroTag: 'mi-ubicacion',
                  tooltip: 'Mi ubicación',
                  onPressed: _ubicar,
                  child: const Icon(Icons.my_location),
                ),
                const SizedBox(height: 16),
                if (puedePedirAyuda)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: colores.tertiary,
                      foregroundColor: colores.onTertiary,
                      minimumSize: const Size.fromHeight(64),
                      textStyle: Theme.of(context).textTheme.titleLarge,
                    ),
                    onPressed: () => _pedirAyuda(),
                    icon: const Icon(Icons.sos, size: 28),
                    label: const Text('Pedir ayuda'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaAvisoActivo extends StatelessWidget {
  const _TarjetaAvisoActivo({required this.servicio, required this.alCancelar});

  final Servicio servicio;
  final VoidCallback alCancelar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final expirado = servicio.expirado;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(servicio.falla.icono, color: tema.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    expirado ? 'Tu aviso expiró sin respuesta' : servicio.estado.texto,
                    style: tema.textTheme.titleMedium,
                  ),
                ),
                if (servicio.estado == EstadoServicio.pendiente && !expirado)
                  const SizedBox.square(
                      dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 8),
              ],
            ),
            const SizedBox(height: 4),
            Text('${servicio.falla.nombre} · ${servicio.vehiculoDesc}'),
            Text('Enviado ${haceCuanto(servicio.creadoEn)}',
                style: tema.textTheme.bodySmall),
            if (expirado)
              const Text('Puedes enviar uno nuevo con el botón de abajo.')
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: alCancelar,
                    child: const Text('Cancelar'),
                  ),
                  if (servicio.estado != EstadoServicio.pendiente)
                    FilledButton.icon(
                      onPressed: () => Navigator.pushNamed(context, Rutas.seguimiento),
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Ver al mecánico'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
