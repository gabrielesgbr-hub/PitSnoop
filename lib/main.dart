import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'core/supabase_client.dart';
import 'features/auth/auth_provider.dart';
import 'features/cliente/vehiculos_provider.dart';
import 'features/mecanico/avisos_provider.dart';
import 'features/mecanico/mecanico_provider.dart';
import 'features/servicio/historial_provider.dart';
import 'features/servicio/servicio_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await inicializarSupabase();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => VehiculosProvider()),
        ChangeNotifierProvider(create: (_) => MecanicoProvider()),
        ChangeNotifierProvider(create: (_) => AvisosProvider()),
        ChangeNotifierProvider(create: (_) => ServicioProvider()),
        ChangeNotifierProvider(create: (_) => HistorialProvider()),
      ],
      child: const App(),
    ),
  );
}
