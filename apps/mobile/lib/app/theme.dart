import 'package:material_ui/material_ui.dart';

import 'palette.g.dart';

/// The only theme file. Colours come from design/brand/colors/palette.json.
abstract final class AppTheme {
  static ThemeData get light => _build(
    ColorScheme.fromSeed(seedColor: PaletteLight.primary).copyWith(
      primary: PaletteLight.primary,
      onPrimary: PaletteLight.onPrimary,
      secondary: PaletteLight.secondary,
      onSecondary: PaletteLight.onSecondary,
      error: PaletteLight.error,
      surface: PaletteLight.surface,
      onSurface: PaletteLight.onSurface,
    ),
    PaletteLight.background,
  );

  static ThemeData get dark => _build(
    ColorScheme.fromSeed(
      seedColor: PaletteDark.primary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: PaletteDark.primary,
      onPrimary: PaletteDark.onPrimary,
      secondary: PaletteDark.secondary,
      onSecondary: PaletteDark.onSecondary,
      error: PaletteDark.error,
      surface: PaletteDark.surface,
      onSurface: PaletteDark.onSurface,
    ),
    PaletteDark.background,
  );

  static ThemeData _build(ColorScheme scheme, Color background) => ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(backgroundColor: background, centerTitle: false),
  );
}
