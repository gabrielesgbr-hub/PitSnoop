import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/menu_lateral.dart';
import '../auth/auth_provider.dart';

/// Home del cliente. El mapa y el botón SOS llegan en el día 3.
class HomeClienteScreen extends StatelessWidget {
  const HomeClienteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nombre = context.watch<AuthProvider>().perfil?.nombre ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Snoop Routes')),
      drawer: const MenuLateral(),
      body: Center(child: Text('Hola, $nombre')),
    );
  }
}
