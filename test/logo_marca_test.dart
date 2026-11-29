import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_ordinario/features/cliente/logo_marca.dart';
import 'package:proyecto_ordinario/features/cliente/vehiculo_model.dart';

void main() {
  test('toda marca de las listas (menos "Otra") tiene logo y su archivo existe', () {
    final marcas = {...marcasAutos, ...marcasMotos}..remove(marcaOtra);
    for (final marca in marcas) {
      final archivo = LogoMarca.archivos[marca];
      expect(archivo, isNotNull, reason: 'sin logo: $marca');
      expect(File('assets/marcas/$archivo.svg').existsSync(), isTrue,
          reason: 'falta assets/marcas/$archivo.svg');
    }
  });
}
