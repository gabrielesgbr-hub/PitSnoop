import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/menu_lateral.dart';
import '../auth/auth_provider.dart';

/// Home del mecánico. El switch de disponible y los avisos llegan en el día 3.
class HomeMecanicoScreen extends StatelessWidget {
  const HomeMecanicoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nombre = context.watch<AuthProvider>().perfil?.nombre ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Panel del mecánico')),
      drawer: const MenuLateral(),
      body: Center(child: Text('Hola, $nombre')),
    );
  }
}
