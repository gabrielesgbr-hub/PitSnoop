import 'package:material_ui/material_ui.dart';

/// Foto de perfil o, si no hay, la inicial.
class AvatarUsuario extends StatelessWidget {
  const AvatarUsuario({super.key, required this.nombre, this.url, this.radio = 20});

  final String nombre;
  final String? url;
  final double radio;

  @override
  Widget build(BuildContext context) {
    final inicial = Text(
      nombre.isEmpty ? '?' : nombre.characters.first.toUpperCase(),
      style: TextStyle(fontSize: radio * 0.8, fontWeight: FontWeight.w600),
    );
    return CircleAvatar(
      radius: radio,
      foregroundImage: url == null ? null : NetworkImage(url!),
      // Si la foto falla, queda la inicial.
      onForegroundImageError: url == null ? null : (_, _) {},
      child: inicial,
    );
  }
}
