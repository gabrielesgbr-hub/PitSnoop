import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/auth/perfil_model.dart';
import '../../features/servicio/servicio_provider.dart';
import '../supabase_client.dart';
import 'avatar_usuario.dart';

/// Drawer de ambos homes. El rol llega del home porque sin internet no hay perfil.
class MenuLateral extends StatelessWidget {
  const MenuLateral({super.key, required this.rol});

  final Rol rol;

  void _abrir(BuildContext context, String ruta, {Object? arguments}) {
    Navigator.pop(context);
    Navigator.pushNamed(context, ruta, arguments: arguments);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final nombre = auth.perfil?.nombre ?? '';
    final rojo = Theme.of(context).colorScheme.error;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(nombre),
            accountEmail: Text(auth.email ?? ''),
            currentAccountPicture: const _AvatarEditable(),
          ),
          if (rol == Rol.cliente)
            ListTile(
              leading: const Icon(Icons.directions_car_outlined),
              title: const Text('Mis vehículos'),
              onTap: () => _abrir(context, Rutas.misVehiculos),
            ),
          if (rol == Rol.mecanico) ...[
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Mi perfil'),
              onTap: () => _abrir(context, Rutas.perfilMecanico,
                  arguments: supabase.auth.currentUser?.id),
            ),
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: const Text('Mi registro'),
              onTap: () => _abrir(context, Rutas.registroMecanico, arguments: false),
            ),
          ],
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Historial'),
            onTap: () => _abrir(context, Rutas.historial, arguments: rol),
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.logout, color: rojo),
            title: Text('Cerrar sesión', style: TextStyle(color: rojo)),
            onTap: () => _confirmarCerrarSesion(context),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmarCerrarSesion(BuildContext context) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Seguro que quieres cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmado != true || !context.mounted) return;

    // Que la siguiente cuenta no vea este servicio.
    context.read<ServicioProvider>().limpiar();
    await context.read<AuthProvider>().cerrarSesion();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, Rutas.login, (_) => false);
  }
}

class _AvatarEditable extends StatefulWidget {
  const _AvatarEditable();

  @override
  State<_AvatarEditable> createState() => _AvatarEditableState();
}

class _AvatarEditableState extends State<_AvatarEditable> {
  bool _subiendo = false;

  Future<void> _cambiar() async {
    final origen = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Foto de perfil')),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (origen == null || !mounted) return;

    final auth = context.read<AuthProvider>();
    final mensajero = ScaffoldMessenger.of(context);
    try {
      final foto = await ImagePicker().pickImage(
        source: origen,
        maxWidth: 600,
        imageQuality: 80,
        preferredCameraDevice: CameraDevice.front,
      );
      if (foto == null) return;
      setState(() => _subiendo = true);
      await auth.cambiarAvatar(File(foto.path));
    } on PlatformException {
      mensajero.showSnackBar(const SnackBar(
          content: Text('No se pudo abrir la cámara o la galería. Revisa los permisos.')));
    } catch (_) {
      mensajero.showSnackBar(const SnackBar(
          content: Text('No se pudo cambiar tu foto. Revisa tu conexión a internet.')));
    }
    if (mounted) setState(() => _subiendo = false);
  }

  @override
  Widget build(BuildContext context) {
    final perfil = context.watch<AuthProvider>().perfil;
    final colores = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: (perfil == null || _subiendo) ? null : _cambiar,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AvatarUsuario(nombre: perfil?.nombre ?? '', url: perfil?.avatarUrl, radio: 36),
          if (_subiendo)
            const Padding(
              padding: EdgeInsets.all(18),
              child: CircularProgressIndicator(strokeWidth: 3),
            )
          else if (perfil != null)
            Align(
              alignment: Alignment.bottomRight,
              child: CircleAvatar(
                radius: 12,
                backgroundColor: colores.primary,
                child: Icon(Icons.edit, size: 14, color: colores.onPrimary),
              ),
            ),
        ],
      ),
    );
  }
}
