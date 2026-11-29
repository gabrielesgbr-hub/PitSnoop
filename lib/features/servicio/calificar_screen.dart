import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/supabase_client.dart';
import '../auth/perfil_model.dart';
import 'servicio_model.dart';
import 'servicio_repository.dart';
import 'tarjeta_contraparte.dart';

/// Argumento: el Servicio finalizado.
class CalificarScreen extends StatefulWidget {
  const CalificarScreen({super.key});

  @override
  State<CalificarScreen> createState() => _CalificarScreenState();
}

class _CalificarScreenState extends State<CalificarScreen> {
  final _comentarioCtrl = TextEditingController();
  int _estrellas = 0;
  bool _enviando = false;

  Servicio get _servicio => ModalRoute.of(context)!.settings.arguments as Servicio;
  bool get _soyCliente => _servicio.clienteId == supabase.auth.currentUser?.id;

  @override
  void dispose() {
    _comentarioCtrl.dispose();
    super.dispose();
  }

  void _irAlHome() => Navigator.pushNamedAndRemoveUntil(
      context, Rutas.homePara(_soyCliente ? Rol.cliente : Rol.mecanico), (_) => false);

  Future<void> _enviar() async {
    setState(() => _enviando = true);
    final comentario = _comentarioCtrl.text.trim();
    try {
      await ServicioRepository()
          .calificar(_servicio, _estrellas, comentario.isEmpty ? null : comentario);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('¡Gracias por calificar!')));
      _irAlHome();
    } on AvisoException catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final servicio = _servicio;
    final contraparteId = _soyCliente ? servicio.mecanicoId : servicio.clienteId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Servicio finalizado'),
        automaticallyImplyLeading: false,
        actions: [TextButton(onPressed: _irAlHome, child: const Text('Omitir'))],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Icon(Icons.task_alt, size: 64, color: tema.colorScheme.primary),
            const SizedBox(height: 12),
            Text('${servicio.falla.nombre} · ${servicio.vehiculoDesc}',
                textAlign: TextAlign.center, style: tema.textTheme.titleMedium),
            if (servicio.precioAcordado != null)
              Text('Precio acordado: \$${servicio.precioAcordado!.toStringAsFixed(2)}',
                  textAlign: TextAlign.center),
            const Divider(height: 32),
            if (contraparteId != null)
              TarjetaContraparte(
                perfilId: contraparteId,
                titulo: _soyCliente ? 'Tu mecánico' : 'Cliente',
              ),
            const SizedBox(height: 16),
            Text(
              _soyCliente ? '¿Cómo te atendió?' : '¿Cómo fue el cliente?',
              textAlign: TextAlign.center,
              style: tema.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    iconSize: 40,
                    tooltip: '$i estrella${i == 1 ? '' : 's'}',
                    onPressed: () => setState(() => _estrellas = i),
                    icon: Icon(
                      i <= _estrellas ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: i <= _estrellas
                          ? tema.colorScheme.secondary
                          : tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _comentarioCtrl,
              maxLines: 3,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Comentario (opcional)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: (_estrellas == 0 || _enviando) ? null : _enviar,
              child: _enviando
                  ? const SizedBox.square(
                      dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Enviar calificación'),
            ),
          ],
        ),
      ),
    );
  }
}
