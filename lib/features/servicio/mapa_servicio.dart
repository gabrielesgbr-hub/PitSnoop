import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/mapa.dart';

/// Encuadra ambos puntos al abrir; después solo se mueven los marcadores.
class MapaServicio extends StatelessWidget {
  const MapaServicio({super.key, required this.cliente, this.mecanico});

  final LatLng cliente;
  final LatLng? mecanico;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return FlutterMap(
      options: MapOptions(
        initialCenter: cliente,
        initialZoom: 15,
        initialCameraFit: mecanico == null
            ? null
            : CameraFit.coordinates(
                coordinates: [cliente, mecanico!],
                padding: const EdgeInsets.all(64),
                maxZoom: 16,
              ),
      ),
      children: [
        const CapaMapa(),
        MarkerLayer(markers: [
          Marker(
            point: cliente,
            width: 40,
            height: 40,
            child: _Pin(
                icono: Icons.car_crash,
                fondo: colores.tertiary,
                frente: colores.onTertiary),
          ),
          if (mecanico != null)
            Marker(
              point: mecanico!,
              width: 40,
              height: 40,
              child: _Pin(
                  icono: Icons.build,
                  fondo: colores.primary,
                  frente: colores.onPrimary),
            ),
        ]),
        const AtribucionMapa(),
      ],
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.icono, required this.fondo, required this.frente});

  final IconData icono;
  final Color fondo;
  final Color frente;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: fondo,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black38)],
      ),
      child: Icon(icono, size: 22, color: frente),
    );
  }
}
