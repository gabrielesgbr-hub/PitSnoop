import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../features/auth/auth_provider.dart';

/// Drawer común a los homes de cliente y mecánico.
class MenuLateral extends StatelessWidget {
  const MenuLateral({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final nombre = auth.perfil?.nombre ?? '';

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(nombre),
            accountEmail: Text(auth.email ?? ''),
            currentAccountPicture: CircleAvatar(
              child: Text(nombre.isEmpty ? '?' : nombre[0].toUpperCase()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Cerrar sesión'),
            onTap: () async {
              await context.read<AuthProvider>().cerrarSesion();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(context, Rutas.login, (_) => false);
            },
          ),
        ],
      ),
    );
  }
}
