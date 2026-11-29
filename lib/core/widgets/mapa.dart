import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

/// Tiles de OpenStreetMap, sin API key. Para modo oscuro: `tileBuilder: darkModeTileBuilder`.
class CapaMapa extends StatelessWidget {
  const CapaMapa({super.key});

  @override
  Widget build(BuildContext context) {
    return TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      // OpenStreetMap exige identificar la app.
      userAgentPackageName: 'com.example.proyecto_ordinario',
    );
  }
}

/// Crédito obligatorio de OpenStreetMap. Es propio porque los widgets de flutter_map
/// usan el tema de flutter/material (no el de material_ui) y se ven en blanco.
class AtribucionMapa extends StatelessWidget {
  const AtribucionMapa({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Align(
      alignment: Alignment.bottomRight,
      child: Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: tema.colorScheme.surface.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text('© OpenStreetMap contributors', style: tema.textTheme.labelSmall),
      ),
    );
  }
}
