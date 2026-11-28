import 'package:material_ui/material_ui.dart';

import 'routes.dart';
import 'theme.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Snoop Routes',
      debugShowCheckedModeBanner: false,
      darkTheme: AppTheme.oscuro,
      themeMode: ThemeMode.dark,
      initialRoute: Rutas.splash,
      routes: Rutas.mapa,
    );
  }
}
