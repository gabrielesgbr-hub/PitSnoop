import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:material_ui/material_ui.dart';

/// Tema de la app: FlexColorScheme `blumineBlue`, siempre en modo oscuro.
abstract final class AppTheme {
  static final ThemeData oscuro = FlexThemeData.dark(
    scheme: FlexScheme.blumineBlue,
    subThemesData: const FlexSubThemesData(
      inputDecoratorBorderType: FlexInputBorderType.outline,
      inputDecoratorRadius: 12,
    ),
  );
}
