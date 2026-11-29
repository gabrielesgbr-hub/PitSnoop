import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:proyecto_ordinario/app/app.dart';
import 'package:proyecto_ordinario/features/auth/auth_provider.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://ejemplo.supabase.co',
      publishableKey: 'clave-falsa',
      authOptions: const FlutterAuthClientOptions(autoRefreshToken: false),
    );
  });

  // Por defecto el onboarding ya se vio; la prueba de primera vez lo reinicia.
  setUp(() => SharedPreferences.setMockInitialValues({'onboarding_visto': true}));

  Future<void> abrirApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(create: (_) => AuthProvider(), child: const App()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('La primera vez muestra la bienvenida y luego el login', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await abrirApp(tester);

    expect(find.text('¿Te quedaste varado?'), findsOneWidget);
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();

    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getBool('onboarding_visto'), isTrue);
  });

  testWidgets('Sin sesión, la app arranca y muestra el login', (tester) async {
    await abrirApp(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('PitSnoop', findRichText: true), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });

  testWidgets('El registro rechaza contraseñas que no coinciden', (tester) async {
    await abrirApp(tester);
    await tester.tap(find.text('¿No tienes cuenta? Regístrate'));
    await tester.pumpAndSettle();

    final campo = find.widgetWithText(TextFormField, 'Contraseña');
    final confirmar = find.widgetWithText(TextFormField, 'Confirmar contraseña');
    await tester.enterText(campo, 'secreta123');
    await tester.enterText(confirmar, 'otra456');
    final boton = find.widgetWithText(FilledButton, 'Crear cuenta');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(find.text('Las contraseñas no coinciden'), findsOneWidget);
  });
}
