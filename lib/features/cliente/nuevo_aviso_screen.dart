import 'dart:io';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/location_service.dart';
import '../servicio/servicio_model.dart';
import '../servicio/servicio_provider.dart';
import '../servicio/servicio_repository.dart';
import 'vehiculo_model.dart';

class NuevoAvisoScreen extends StatefulWidget {
  const NuevoAvisoScreen({super.key});

  @override
  State<NuevoAvisoScreen> createState() => _NuevoAvisoScreenState();
}

class _NuevoAvisoScreenState extends State<NuevoAvisoScreen> {
  static const _maxFotos = 3;

  final _descripcionCtrl = TextEditingController();
  Vehiculo? _vehiculo;
  String? _tipoFalla;
  bool _motorEnciende = false;
  final _fotos = <File>[];

  Position? _posicion;
  String? _errorUbicacion;
  bool _ubicando = false;

  bool _mostrarErrores = false;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ubicar());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Falla preseleccionada (p. ej. 'choque' desde el acelerómetro).
    _tipoFalla ??= ModalRoute.of(context)?.settings.arguments as String?;
  }

  @override
  void dispose() {
    _descripcionCtrl.dispose();
    super.dispose();
  }

  Future<void> _ubicar() async {
    setState(() {
      _ubicando = true;
      _errorUbicacion = null;
    });
    try {
      final posicion = await LocationService.obtenerActual();
      if (mounted) setState(() => _posicion = posicion);
    } on UbicacionException catch (e) {
      if (mounted) setState(() => _errorUbicacion = e.mensaje);
    }
    if (mounted) setState(() => _ubicando = false);
  }

  Future<void> _elegirVehiculo() async {
    final vehiculo =
        await Navigator.pushNamed(context, Rutas.misVehiculos, arguments: true)
            as Vehiculo?;
    if (vehiculo != null) setState(() => _vehiculo = vehiculo);
  }

  Future<void> _agregarFoto(ImageSource origen) async {
    try {
      final foto = await ImagePicker()
          .pickImage(source: origen, maxWidth: 1600, imageQuality: 75);
      if (foto != null) setState(() => _fotos.add(File(foto.path)));
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No se pudo abrir la cámara o la galería. Revisa los permisos.')));
    }
  }

  Future<void> _enviar() async {
    setState(() => _mostrarErrores = true);
    if (_vehiculo == null || _tipoFalla == null || _posicion == null) return;

    setState(() => _enviando = true);
    final vehiculo = _vehiculo!;
    final descripcion = _descripcionCtrl.text.trim();
    try {
      final fallidas = await context.read<ServicioProvider>().crearAviso(
            NuevoAviso(
              vehiculoDesc: [vehiculo.nombre, vehiculo.detalle]
                  .where((t) => t.isNotEmpty)
                  .join(' · '),
              tipoFalla: _tipoFalla!,
              descripcion: descripcion.isEmpty ? null : descripcion,
              motorEnciende: _motorEnciende,
              lat: _posicion!.latitude,
              lng: _posicion!.longitude,
            ),
            _fotos,
          );
      if (!mounted) return;
      Navigator.pop(context, fallidas);
    } on AvisoException catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Pedir ayuda')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text('Vehículo', style: tema.textTheme.titleLarge),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.directions_car_outlined),
                title: Text(_vehiculo?.nombre ?? 'Elige tu vehículo'),
                subtitle: (_vehiculo?.detalle.isNotEmpty ?? false)
                    ? Text(_vehiculo!.detalle)
                    : null,
                trailing: const Icon(Icons.chevron_right),
                onTap: _elegirVehiculo,
              ),
            ),
            if (_mostrarErrores && _vehiculo == null)
              const _TextoError('Elige el vehículo'),
            const SizedBox(height: 24),

            Text('¿Qué le pasa?', style: tema.textTheme.titleLarge),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: TipoFalla.todos.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.05,
              ),
              itemBuilder: (context, i) {
                final tipo = TipoFalla.todos[i];
                final elegido = tipo.clave == _tipoFalla;
                return Material(
                  color: elegido
                      ? colores.primaryContainer
                      : colores.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() => _tipoFalla = tipo.clave),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(tipo.icono,
                              size: 32,
                              color: elegido
                                  ? colores.onPrimaryContainer
                                  : colores.primary),
                          const SizedBox(height: 6),
                          Text(
                            tipo.nombre,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: tema.textTheme.labelMedium?.copyWith(
                                color: elegido ? colores.onPrimaryContainer : null),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            if (_mostrarErrores && _tipoFalla == null)
              const _TextoError('Elige el tipo de falla'),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _motorEnciende,
              onChanged: (valor) => setState(() => _motorEnciende = valor),
              title: const Text('¿Enciende el motor?'),
              subtitle: Text(_motorEnciende ? 'Sí enciende' : 'No enciende'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descripcionCtrl,
              maxLines: 3,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Describe la falla (opcional)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),

            Text('Fotos (opcional)', style: tema.textTheme.titleLarge),
            const SizedBox(height: 8),
            SizedBox(
              height: 96,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < _fotos.length; i++)
                    _MiniaturaFoto(
                      foto: _fotos[i],
                      alQuitar: () => setState(() => _fotos.removeAt(i)),
                    ),
                  if (_fotos.length < _maxFotos) ...[
                    _BotonFoto(
                      icono: Icons.photo_camera_outlined,
                      texto: 'Cámara',
                      alTocar: () => _agregarFoto(ImageSource.camera),
                    ),
                    _BotonFoto(
                      icono: Icons.photo_library_outlined,
                      texto: 'Galería',
                      alTocar: () => _agregarFoto(ImageSource.gallery),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text('Ubicación', style: tema.textTheme.titleLarge),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: _ubicando
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(
                        _posicion != null ? Icons.my_location : Icons.location_off,
                        color: _posicion != null ? colores.primary : colores.error,
                      ),
                title: Text(_ubicando
                    ? 'Obteniendo tu ubicación…'
                    : _posicion != null
                        ? 'Ubicación lista'
                        : 'Sin ubicación'),
                subtitle: _errorUbicacion != null
                    ? Text(_errorUbicacion!)
                    : _posicion != null
                        ? Text('Precisión aprox. ${_posicion!.accuracy.round()} m')
                        : null,
                trailing: _ubicando
                    ? null
                    : IconButton(
                        tooltip: 'Actualizar ubicación',
                        icon: const Icon(Icons.refresh),
                        onPressed: _ubicar,
                      ),
              ),
            ),
            if (_mostrarErrores && _posicion == null && !_ubicando)
              const _TextoError('Necesitamos tu ubicación para enviar el aviso'),
            const SizedBox(height: 32),

            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: colores.tertiary,
                foregroundColor: colores.onTertiary,
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: _enviando ? null : _enviar,
              icon: _enviando
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.sos),
              label: const Text('Enviar aviso'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniaturaFoto extends StatelessWidget {
  const _MiniaturaFoto({required this.foto, required this.alQuitar});

  final File foto;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(foto, width: 96, height: 96, fit: BoxFit.cover),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              iconSize: 16,
              tooltip: 'Quitar foto',
              onPressed: alQuitar,
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonFoto extends StatelessWidget {
  const _BotonFoto({required this.icono, required this.texto, required this.alTocar});

  final IconData icono;
  final String texto;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SizedBox(
        width: 96,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: alTocar,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [Icon(icono), const SizedBox(height: 4), Text(texto)],
          ),
        ),
      ),
    );
  }
}

class _TextoError extends StatelessWidget {
  const _TextoError(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(texto, style: TextStyle(color: Theme.of(context).colorScheme.error)),
    );
  }
}
