import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/formato.dart';
import '../servicio/mapa_servicio.dart';
import '../servicio/servicio_provider.dart';
import '../servicio/tarjeta_contraparte.dart';

class SeguimientoScreen extends StatefulWidget {
  const SeguimientoScreen({super.key});

  @override
  State<SeguimientoScreen> createState() => _SeguimientoScreenState();
}

class _SeguimientoScreenState extends State<SeguimientoScreen> {
  bool _saliendo = false;

  void _salir() {
    if (_saliendo) return;
    _saliendo = true;
    final finalizado = context.read<ServicioProvider>().tomarFinalizado();
    if (finalizado != null) {
      Navigator.pushReplacementNamed(context, Rutas.calificar, arguments: finalizado);
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('El servicio fue cancelado.')));
    Navigator.pop(context);
  }

  Future<void> _cancelar() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar servicio'),
        content: const Text('El mecánico ya va hacia ti. ¿Seguro que quieres cancelar?'),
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
    final provider = context.watch<ServicioProvider>();
    final servicio = provider.activo;
    if (servicio == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _salir());
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final tema = Theme.of(context);
    final yo = LatLng(servicio.lat, servicio.lng);
    final mecanico = (servicio.mecanicoLat == null || servicio.mecanicoLng == null)
        ? null
        : LatLng(servicio.mecanicoLat!, servicio.mecanicoLng!);

    return Scaffold(
      appBar: AppBar(title: Text(servicio.estado.texto)),
      body: Column(
        children: [
          Expanded(
            // La key reencuadra el mapa al llegar la primera posición.
            child: MapaServicio(
              key: ValueKey(mecanico != null),
              cliente: yo,
              mecanico: mecanico,
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mecanico == null
                        ? 'Esperando la ubicación del mecánico…'
                        : 'Tu mecánico está a '
                            '${formatearDistancia(const Distance().as(LengthUnit.Meter, mecanico, yo))}',
                    style: tema.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text('${servicio.falla.nombre} · ${servicio.vehiculoDesc}',
                      style: tema.textTheme.bodySmall),
                  const Divider(height: 24),
                  if (servicio.mecanicoId != null)
                    TarjetaContraparte(perfilId: servicio.mecanicoId!, titulo: 'Tu mecánico'),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _cancelar,
                      child: const Text('Cancelar servicio'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
