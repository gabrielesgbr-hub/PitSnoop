import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:material_ui/material_ui.dart';

/// Tema oscuro blumineBlue (base: docs/APP_THEME_ORIGINAL.md).
abstract final class AppTheme {
  static const _fuenteTitulos = 'BarlowSemiCondensed';
  static const _fuenteCuerpo = 'Inter';

  /// Ámbar solo para acciones urgentes (SOS, alertas).
  static const _ambarUrgente = Color(0xFFFFB300);
  static const _ambarUrgenteContenedor = Color(0xFF6B4E00);

  static const _estiloTitulo = TextStyle(
    fontFamily: _fuenteTitulos,
    fontWeight: FontWeight.w600,
  );

  static final ThemeData oscuro = FlexThemeData.dark(
    scheme: FlexScheme.blumineBlue,
    tertiary: _ambarUrgente,
    tertiaryLightRef: _ambarUrgente,
    tertiaryContainer: _ambarUrgenteContenedor,
    surfaceMode: FlexSurfaceMode.highScaffoldLowSurface,
    blendLevel: 18,
    subThemesData: const FlexSubThemesData(
      interactionEffects: true,
      tintedDisabledControls: true,
      blendOnColors: true,
      useM2StyleDividerInM3: true,
      inputDecoratorIsFilled: true,
      inputDecoratorBorderType: FlexInputBorderType.outline,
      alignedDropdown: true,
      navigationRailUseIndicator: true,
      defaultRadius: 16,
    ),
    visualDensity: FlexColorScheme.comfortablePlatformDensity,
    cupertinoOverrideTheme: const CupertinoThemeData(applyThemeToAll: true),
    fontFamily: _fuenteCuerpo,
    textTheme: const TextTheme(
      displayLarge: _estiloTitulo,
      displayMedium: _estiloTitulo,
      displaySmall: _estiloTitulo,
      headlineLarge: _estiloTitulo,
      headlineMedium: _estiloTitulo,
      headlineSmall: _estiloTitulo,
      titleLarge: _estiloTitulo,
      titleMedium: _estiloTitulo,
      titleSmall: _estiloTitulo,
    ),
  );
}
