import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/formato.dart';
import '../../core/location_service.dart';
import '../servicio/mapa_servicio.dart';
import '../servicio/servicio_model.dart';
import '../servicio/servicio_provider.dart';
import '../servicio/tarjeta_contraparte.dart';

/// Mientras está abierta, comparte la ubicación del mecánico.
class ServicioActivoScreen extends StatefulWidget {
  const ServicioActivoScreen({super.key});

  @override
  State<ServicioActivoScreen> createState() => _ServicioActivoScreenState();
}

class _ServicioActivoScreenState extends State<ServicioActivoScreen> {
  late final ServicioProvider _servicio;
  String? _errorUbicacion;
  bool _saliendo = false;

  @override
  void initState() {
    super.initState();
    _servicio = context.read<ServicioProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _compartirUbicacion());
  }

  @override
  void dispose() {
    _servicio.detenerEnvioUbicacion();
    super.dispose();
  }

  Future<void> _compartirUbicacion() async {
    setState(() => _errorUbicacion = null);
    try {
      await _servicio.iniciarEnvioUbicacion();
    } on UbicacionException catch (e) {
      if (mounted) setState(() => _errorUbicacion = e.mensaje);
    }
  }

  bool _cambiando = false;

  Future<void> _avanzar(EstadoServicio estado) async {
    setState(() => _cambiando = true);
    try {
      await _servicio.avanzar(estado);
    } catch (_) {
      _mostrarError();
    }
    if (mounted) setState(() => _cambiando = false);
  }

  Future<void> _finalizar() async {
    final precio = await showDialog<double>(
      context: context,
      builder: (_) => const _DialogoPrecio(),
    );
    if (precio == null || !mounted) return;
    setState(() => _cambiando = true);
    _saliendo = true; // evita el diálogo de "cancelado"
    try {
      final finalizado = await _servicio.finalizar(precio);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, Rutas.calificar, arguments: finalizado);
    } catch (_) {
      _saliendo = false;
      _mostrarError();
      if (mounted) setState(() => _cambiando = false);
    }
  }

  Future<void> _cancelar() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar servicio'),
        content: const Text('El cliente se quedará sin ayuda. ¿Seguro que quieres cancelar?'),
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
      await _servicio.cancelar();
    } catch (_) {
      _mostrarError();
    }
  }

  void _mostrarError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('No se pudo actualizar el servicio. Revisa tu conexión.')));
  }

  Future<void> _salir(Servicio? terminado) async {
    if (_saliendo) return;
    _saliendo = true;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Servicio terminado'),
        content: Text(terminado?.estado == EstadoServicio.finalizado
            ? 'El servicio terminó.'
            : 'El servicio fue cancelado.'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, Rutas.homeMecanico, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ServicioProvider>();
    final servicio = provider.activo;
    if (servicio == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _salir(provider.terminado));
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final tema = Theme.of(context);
    final cliente = LatLng(servicio.lat, servicio.lng);
    final yo = provider.miPosicion;

    return Scaffold(
      appBar: AppBar(title: Text(servicio.estado.texto)),
      body: Column(
        children: [
          Expanded(
            // La key reencuadra el mapa al llegar la primera posición.
            child: MapaServicio(
              key: ValueKey(yo != null),
              cliente: cliente,
              mecanico: yo,
            ),
          ),
          if (_errorUbicacion != null)
            MaterialBanner(
              content: Text(_errorUbicacion!),
              leading: const Icon(Icons.location_off),
              actions: [
                TextButton(onPressed: _compartirUbicacion, child: const Text('Reintentar')),
              ],
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(servicio.falla.icono, color: tema.colorScheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('${servicio.falla.nombre} · ${servicio.vehiculoDesc}',
                            style: tema.textTheme.titleMedium),
                      ),
                    ],
                  ),
                  if (servicio.descripcion != null) ...[
                    const SizedBox(height: 4),
                    Text(servicio.descripcion!),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    [
                      servicio.motorEnciende ? 'El motor enciende' : 'El motor no enciende',
                      if (yo != null)
                        'a ${formatearDistancia(const Distance().as(LengthUnit.Meter, yo, cliente))}',
                    ].join(' · '),
                    style: tema.textTheme.bodySmall,
                  ),
                  const Divider(height: 24),
                  TarjetaContraparte(perfilId: servicio.clienteId!, titulo: 'Cliente'),
                  const SizedBox(height: 8),
                  _BotonesEstado(
                    estado: servicio.estado,
                    ocupado: _cambiando,
                    alAvanzar: _avanzar,
                    alFinalizar: _finalizar,
                    alCancelar: _cancelar,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.share_location,
                          size: 18, color: tema.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'El cliente ve tu ubicación mientras esta pantalla esté abierta.',
                          style: tema.textTheme.bodySmall,
                        ),
                      ),
                    ],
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

/// aceptado → en camino → en sitio → finalizado.
class _BotonesEstado extends StatelessWidget {
  const _BotonesEstado({
    required this.estado,
    required this.ocupado,
    required this.alAvanzar,
    required this.alFinalizar,
    required this.alCancelar,
  });

  final EstadoServicio estado;
  final bool ocupado;
  final void Function(EstadoServicio) alAvanzar;
  final VoidCallback alFinalizar;
  final VoidCallback alCancelar;

  @override
  Widget build(BuildContext context) {
    final (texto, icono, accion) = switch (estado) {
      EstadoServicio.aceptado => (
          'Voy en camino',
          Icons.directions_car,
          () => alAvanzar(EstadoServicio.enCamino)
        ),
      EstadoServicio.enCamino => (
          'Llegué',
          Icons.place,
          () => alAvanzar(EstadoServicio.enSitio)
        ),
      _ => ('Finalizar servicio', Icons.task_alt, alFinalizar),
    };
    return Row(
      children: [
        TextButton(onPressed: ocupado ? null : alCancelar, child: const Text('Cancelar')),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: ocupado ? null : accion,
            icon: ocupado
                ? const SizedBox.square(
                    dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(icono),
            label: Text(texto),
          ),
        ),
      ],
    );
  }
}

class _DialogoPrecio extends StatefulWidget {
  const _DialogoPrecio();

  @override
  State<_DialogoPrecio> createState() => _DialogoPrecioState();
}

class _DialogoPrecioState extends State<_DialogoPrecio> {
  final _formKey = GlobalKey<FormState>();
  final _precioCtrl = TextEditingController();

  @override
  void dispose() {
    _precioCtrl.dispose();
    super.dispose();
  }

  void _aceptar() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, double.parse(_precioCtrl.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Finalizar servicio'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _precioCtrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          decoration: const InputDecoration(
            labelText: 'Precio acordado',
            prefixText: '\$ ',
            helperText: 'Se paga en efectivo al mecánico.',
          ),
          validator: (v) {
            final precio = double.tryParse(v ?? '');
            if (precio == null) return 'Escribe el precio';
            if (precio > 99999) return 'Precio demasiado alto';
            return null;
          },
          onFieldSubmitted: (_) => _aceptar(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _aceptar, child: const Text('Finalizar')),
      ],
    );
  }
}
