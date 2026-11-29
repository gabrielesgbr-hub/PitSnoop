import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:proyecto_ordinario/features/cliente/nuevo_vehiculo_screen.dart';
import 'package:proyecto_ordinario/features/cliente/vehiculos_provider.dart';

void main() {
  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => VehiculosProvider(),
      child: const MaterialApp(home: NuevoVehiculoScreen()),
    ));
  }

  Future<void> abrirMarcas(WidgetTester tester) async {
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
  }

  testWidgets('Auto muestra marcas de autos y Moto marcas de motos', (tester) async {
    await abrir(tester);
    await abrirMarcas(tester);
    expect(find.text('Chevrolet'), findsWidgets);
    expect(find.text('Ducati'), findsNothing);
    await tester.tapAt(const Offset(5, 5)); // cierra el menú
    await tester.pumpAndSettle();

    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    await abrirMarcas(tester);
    expect(find.text('Ducati'), findsWidgets);
    expect(find.text('Chevrolet'), findsNothing);
  });

  testWidgets('"Otra" pide escribir la marca', (tester) async {
    await abrir(tester);
    expect(find.text('¿Qué marca?'), findsNothing);

    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    await abrirMarcas(tester);
    await tester.scrollUntilVisible(find.text('Otra'), 100,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Otra'));
    await tester.pumpAndSettle();

    expect(find.text('¿Qué marca?'), findsOneWidget);
  });
}
