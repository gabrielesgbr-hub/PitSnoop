import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../auth/perfil_model.dart';
import 'historial_provider.dart';
import 'servicio_model.dart';

/// Argumento: el Rol del usuario.
class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  Rol get _rol => ModalRoute.of(context)!.settings.arguments as Rol;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.read<HistorialProvider>().cargar(_rol));
  }

  String _fecha(DateTime f) =>
      '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HistorialProvider>();
    final servicios = provider.servicios;
    final tema = Theme.of(context);

    final Widget lista;
    if (servicios.isEmpty && provider.cargando) {
      lista = const Center(child: CircularProgressIndicator());
    } else if (servicios.isEmpty) {
      lista = ListView(
        padding: const EdgeInsets.all(32),
        children: [
          const SizedBox(height: 64),
          Icon(Icons.history, size: 72, color: tema.colorScheme.primary),
          const SizedBox(height: 16),
          Text('Aún no tienes servicios terminados',
              textAlign: TextAlign.center, style: tema.textTheme.titleLarge),
        ],
      );
    } else {
      lista = ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: servicios.length,
        itemBuilder: (context, i) {
          final servicio = servicios[i];
          final finalizado = servicio.estado == EstadoServicio.finalizado;
          return Card(
            child: ListTile(
              leading: CircleAvatar(child: Icon(servicio.falla.icono)),
              title: Text(servicio.falla.nombre, style: tema.textTheme.titleMedium),
              subtitle: Text([
                servicio.vehiculoDesc,
                _fecha(servicio.creadoEn),
                if (finalizado && servicio.precioAcordado != null)
                  '\$${servicio.precioAcordado!.toStringAsFixed(2)}',
              ].join('\n')),
              isThreeLine: true,
              trailing: provider.puedeCalificar(servicio)
                  ? FilledButton.tonal(
                      onPressed: () => Navigator.pushNamed(context, Rutas.calificar,
                          arguments: servicio),
                      child: const Text('Calificar'),
                    )
                  : Chip(
                      label: Text(finalizado ? 'Finalizado' : 'Cancelado'),
                      visualDensity: VisualDensity.compact,
                    ),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Historial')),
      body: Column(
        children: [
          if (provider.sinConexion)
            Container(
              width: double.infinity,
              color: tema.colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: const Row(
                children: [
                  Icon(Icons.cloud_off, size: 20),
                  SizedBox(width: 12),
                  Expanded(child: Text('Sin conexión: mostrando lo guardado en el teléfono.')),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => provider.cargar(_rol),
              child: lista,
            ),
          ),
        ],
      ),
    );
  }
}
