import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/formato.dart';
import '../servicio/mapa_servicio.dart';
import '../servicio/servicio_model.dart';
import '../servicio/servicio_provider.dart';
import '../servicio/servicio_repository.dart';
import 'avisos_provider.dart';

/// Argumento: el aviso (Servicio).
class DetalleAvisoScreen extends StatefulWidget {
  const DetalleAvisoScreen({super.key});

  @override
  State<DetalleAvisoScreen> createState() => _DetalleAvisoScreenState();
}

class _DetalleAvisoScreenState extends State<DetalleAvisoScreen> {
  late final Servicio _aviso;
  late final Future<List<String>> _fotos;
  bool _iniciado = false;
  bool _aceptando = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciado) return;
    _iniciado = true;
    _aviso = ModalRoute.of(context)!.settings.arguments as Servicio;
    _fotos = ServicioRepository().fotos(_aviso.id);
  }

  Future<void> _aceptar() async {
    setState(() => _aceptando = true);
    final avisos = context.read<AvisosProvider>();
    try {
      final gano = await context.read<ServicioProvider>().aceptar(_aviso);
      if (!mounted) return;
      if (gano) {
        avisos.detener();
        Navigator.pushReplacementNamed(context, Rutas.servicioActivo);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Otro mecánico aceptó este aviso primero.')));
        avisos.actualizar();
        Navigator.pop(context);
      }
    } on AvisoException catch (e) {
      if (!mounted) return;
      setState(() => _aceptando = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
    }
  }

  void _verFoto(String url) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: InteractiveViewer(child: Image.network(url, fit: BoxFit.contain)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final falla = _aviso.falla;
    final miUbicacion = context.watch<AvisosProvider>().miUbicacion;

    return Scaffold(
      appBar: AppBar(title: Text(falla.nombre)),
      body: ListView(
        children: [
          SizedBox(
            height: 240,
            child: MapaServicio(
              cliente: LatLng(_aviso.lat, _aviso.lng),
              mecanico: miUbicacion,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(child: Icon(falla.icono)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(_aviso.vehiculoDesc, style: tema.textTheme.titleMedium),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _Dato(
                  icono: Icons.near_me_outlined,
                  texto: _aviso.distanciaM == null
                      ? 'Distancia desconocida'
                      : 'A ${formatearDistancia(_aviso.distanciaM!)} de ti',
                ),
                _Dato(
                  icono: Icons.schedule,
                  texto: 'Enviado ${haceCuanto(_aviso.creadoEn)}',
                ),
                _Dato(
                  icono: _aviso.motorEnciende
                      ? Icons.check_circle_outline
                      : Icons.highlight_off,
                  texto: _aviso.motorEnciende
                      ? 'El motor enciende'
                      : 'El motor no enciende',
                ),
                if (_aviso.descripcion != null) ...[
                  const SizedBox(height: 16),
                  Text('Descripción', style: tema.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(_aviso.descripcion!),
                ],
                const SizedBox(height: 24),
                Text('Fotos', style: tema.textTheme.titleSmall),
                const SizedBox(height: 8),
                FutureBuilder<List<String>>(
                  future: _fotos,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator();
                    }
                    if (snapshot.hasError) {
                      return const Text('No se pudieron cargar las fotos.');
                    }
                    final urls = snapshot.data!;
                    if (urls.isEmpty) return const Text('El cliente no envió fotos.');
                    return SizedBox(
                      height: 110,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: urls.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, i) => GestureDetector(
                          onTap: () => _verFoto(urls[i]),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              urls[i],
                              width: 110,
                              height: 110,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 110,
                                color: tema.colorScheme.surfaceContainerHighest,
                                child: const Icon(Icons.broken_image_outlined),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _aceptando ? null : _aceptar,
            icon: _aceptando
                ? const SizedBox.square(
                    dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.handshake_outlined),
            label: const Text('Aceptar servicio'),
          ),
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icono, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(texto)),
        ],
      ),
    );
  }
}
