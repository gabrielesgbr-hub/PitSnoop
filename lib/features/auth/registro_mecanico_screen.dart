import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../mecanico/mecanico_model.dart';
import '../mecanico/mecanico_provider.dart';

/// Argumento: true si viene del registro.
class RegistroMecanicoScreen extends StatefulWidget {
  const RegistroMecanicoScreen({super.key});

  @override
  State<RegistroMecanicoScreen> createState() => _RegistroMecanicoScreenState();
}

class _RegistroMecanicoScreenState extends State<RegistroMecanicoScreen> {
  final _especialidades = <String>{};
  File? _fotoIne;
  bool _mostrarErrores = false;
  bool _guardando = false;

  bool get _desdeRegistro => ModalRoute.of(context)?.settings.arguments == true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargarDatos());
  }

  Future<void> _cargarDatos() async {
    final provider = context.read<MecanicoProvider>();
    await provider.cargar();
    if (!mounted || provider.mecanico == null) return;
    setState(() => _especialidades.addAll(provider.mecanico!.especialidades));
  }

  Future<void> _elegirFoto(ImageSource origen) async {
    try {
      final foto = await ImagePicker()
          .pickImage(source: origen, maxWidth: 1600, imageQuality: 75);
      if (foto != null) setState(() => _fotoIne = File(foto.path));
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No se pudo abrir la cámara o la galería. Revisa los permisos.')));
    }
  }

  void _irAlHome() =>
      Navigator.pushNamedAndRemoveUntil(context, Rutas.homeMecanico, (_) => false);

  Future<void> _guardar(bool yaTieneIne) async {
    setState(() => _mostrarErrores = true);
    if (_especialidades.isEmpty || (!yaTieneIne && _fotoIne == null)) return;

    setState(() => _guardando = true);
    try {
      await context.read<MecanicoProvider>().guardarRegistro(
            especialidades: especialidadesMecanico
                .where(_especialidades.contains)
                .toList(),
            fotoIne: _fotoIne,
          );
      if (!mounted) return;
      if (_desdeRegistro) {
        _irAlHome();
      } else {
        Navigator.pop(context);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No se pudo guardar. Revisa tu conexión a internet.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MecanicoProvider>();
    final tema = Theme.of(context);
    final yaTieneIne = provider.mecanico?.ineUrl != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_desdeRegistro ? 'Completa tu registro' : 'Mi registro'),
        actions: [
          if (_desdeRegistro)
            TextButton(onPressed: _irAlHome, child: const Text('Después')),
        ],
      ),
      body: provider.cargando
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text('Especialidades', style: tema.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  const Text('Marca los servicios que puedes atender.'),
                  const SizedBox(height: 8),
                  for (final especialidad in especialidadesMecanico)
                    CheckboxListTile(
                      value: _especialidades.contains(especialidad),
                      title: Text(especialidad),
                      contentPadding: EdgeInsets.zero,
                      onChanged: (marcado) => setState(() => marcado == true
                          ? _especialidades.add(especialidad)
                          : _especialidades.remove(especialidad)),
                    ),
                  if (_mostrarErrores && _especialidades.isEmpty)
                    _TextoError('Elige al menos una especialidad'),
                  const SizedBox(height: 24),
                  Text('Identificación (INE)', style: tema.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  const Text(
                      'Es obligatoria para poder recibir servicios. Solo tú puedes verla.'),
                  const SizedBox(height: 12),
                  _VistaIne(foto: _fotoIne, yaSubida: yaTieneIne),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _elegirFoto(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Tomar foto'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _elegirFoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Galería'),
                        ),
                      ),
                    ],
                  ),
                  if (_mostrarErrores && !yaTieneIne && _fotoIne == null)
                    _TextoError('Sube una foto de tu INE'),
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: _guardando ? null : () => _guardar(yaTieneIne),
                    child: _guardando
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Guardar'),
                  ),
                ],
              ),
            ),
    );
  }
}

class _VistaIne extends StatelessWidget {
  const _VistaIne({required this.foto, required this.yaSubida});

  final File? foto;
  final bool yaSubida;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final Widget contenido;
    if (foto != null) {
      contenido = Image.file(foto!, fit: BoxFit.cover);
    } else {
      contenido = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(yaSubida ? Icons.verified_outlined : Icons.badge_outlined,
              size: 48, color: colores.primary),
          const SizedBox(height: 8),
          Text(yaSubida
              ? 'INE subida. Puedes reemplazarla.'
              : 'Aún no has subido tu INE'),
        ],
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 200,
        color: colores.surfaceContainerHighest,
        child: contenido,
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
      padding: const EdgeInsets.only(top: 4),
      child: Text(texto,
          style: TextStyle(color: Theme.of(context).colorScheme.error)),
    );
  }
}
