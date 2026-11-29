import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import 'vehiculo_model.dart';
import 'vehiculos_provider.dart';

class MisVehiculosScreen extends StatefulWidget {
  const MisVehiculosScreen({super.key});

  @override
  State<MisVehiculosScreen> createState() => _MisVehiculosScreenState();
}

class _MisVehiculosScreenState extends State<MisVehiculosScreen> {
  /// Argumento: true para elegir un vehículo y regresarlo con pop.
  bool get _seleccionar => ModalRoute.of(context)?.settings.arguments == true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => context.read<VehiculosProvider>().cargar());
  }

  Future<void> _agregar() async {
    final nuevo = await Navigator.pushNamed(context, Rutas.nuevoVehiculo) as Vehiculo?;
    if (nuevo == null || !mounted) return;
    if (_seleccionar) {
      Navigator.pop(context, nuevo);
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Se agregó ${nuevo.nombre}')));
  }

  Future<void> _eliminar(Vehiculo vehiculo) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar vehículo'),
        content: Text('¿Eliminar ${vehiculo.nombre}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
    try {
      await context.read<VehiculosProvider>().eliminar(vehiculo);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No se pudo eliminar. Revisa tu conexión a internet.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VehiculosProvider>();
    final vehiculos = provider.vehiculos;

    return Scaffold(
      appBar: AppBar(
          title: Text(_seleccionar ? 'Elige tu vehículo' : 'Mis vehículos')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _agregar,
        icon: const Icon(Icons.add),
        label: const Text('Agregar'),
      ),
      body: Column(
        children: [
          if (provider.sinConexion) const _AvisoSinConexion(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: provider.cargar,
              child: vehiculos.isEmpty
                  ? _ListaVacia(cargando: provider.cargando)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                      itemCount: vehiculos.length,
                      itemBuilder: (context, i) {
                        final vehiculo = vehiculos[i];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.directions_car_outlined),
                            title: Text(vehiculo.nombre),
                            subtitle: vehiculo.detalle.isEmpty
                                ? null
                                : Text(vehiculo.detalle),
                            onTap: _seleccionar
                                ? () => Navigator.pop(context, vehiculo)
                                : null,
                            trailing: _seleccionar
                                ? const Icon(Icons.chevron_right)
                                : IconButton(
                                    tooltip: 'Eliminar',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _eliminar(vehiculo),
                                  ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvisoSinConexion extends StatelessWidget {
  const _AvisoSinConexion();

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: colores.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 20, color: colores.onSurfaceVariant),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Sin conexión: mostrando lo guardado en el teléfono.'),
          ),
        ],
      ),
    );
  }
}

class _ListaVacia extends StatelessWidget {
  const _ListaVacia({required this.cargando});

  final bool cargando;

  @override
  Widget build(BuildContext context) {
    if (cargando) return const Center(child: CircularProgressIndicator());
    // ListView para que funcione "jalar para actualizar".
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 64),
        Icon(Icons.directions_car_outlined,
            size: 72, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 16),
        Text('Aún no tienes vehículos',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(
          'Agrégalos para elegirlos rápido cuando pidas ayuda.',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
