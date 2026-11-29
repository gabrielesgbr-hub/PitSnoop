import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/widgets/avatar_usuario.dart';
import 'servicio_model.dart';
import 'servicio_repository.dart';

/// Tocar el teléfono lo copia.
class TarjetaContraparte extends StatefulWidget {
  const TarjetaContraparte({super.key, required this.perfilId, required this.titulo});

  final String perfilId;
  final String titulo;

  @override
  State<TarjetaContraparte> createState() => _TarjetaContraparteState();
}

class _TarjetaContraparteState extends State<TarjetaContraparte> {
  late final Future<Contraparte> _contraparte =
      ServicioRepository().contraparte(widget.perfilId);

  void _copiar(String telefono) {
    Clipboard.setData(ClipboardData(text: telefono));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Teléfono copiado')));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Contraparte>(
      future: _contraparte,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const ListTile(
            contentPadding: EdgeInsets.zero,
            title: LinearProgressIndicator(),
          );
        }
        if (snapshot.hasError) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(widget.titulo),
            subtitle: const Text('No se pudieron cargar sus datos.'),
          );
        }
        final persona = snapshot.data!;
        final calificacion = persona.calificacionProm;
        final esMecanico = persona.calificacionProm != null;
        return ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: esMecanico
              ? () => Navigator.pushNamed(context, Rutas.perfilMecanico,
                  arguments: widget.perfilId)
              : null,
          leading: AvatarUsuario(nombre: persona.nombre, url: persona.avatarUrl),
          title: Text(persona.nombre),
          subtitle: Text([
            widget.titulo,
            if (calificacion != null && calificacion > 0)
              '★ ${calificacion.toStringAsFixed(1)}',
            if (esMecanico) 'Ver perfil',
          ].join(' · ')),
          trailing: persona.telefono == null
              ? null
              : TextButton.icon(
                  onPressed: () => _copiar(persona.telefono!),
                  icon: const Icon(Icons.phone_outlined),
                  label: Text(persona.telefono!),
                ),
        );
      },
    );
  }
}
