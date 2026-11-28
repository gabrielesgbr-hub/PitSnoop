import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'core/supabase_client.dart';
import 'features/auth/auth_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await inicializarSupabase();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: const App(),
    ),
  );
}
