import 'package:material_ui/material_ui.dart';

import 'palette.g.dart';

/// The only theme file. Colours come from design/brand/colors/palette.json
/// (brand kit); type is Plus Jakarta Sans (headings, UI labels) + Inter (body).
///
/// Contrast: white or teal text on teal/white fails WCAG AA, so teal is a
/// fill (buttons, selection, voice) with Deep Navy text on it, and links and
/// text buttons are navy. Coral marks alerts (borders, icons, containers);
/// alert text stays navy on Light Coral.
abstract final class AppTheme {
  static const heading = 'PlusJakartaSans';
  static const body = 'Inter';

  static const radius = 20.0;
  static const fieldRadius = 14.0;

  static ThemeData get light => _build(
    const ColorScheme(
      brightness: Brightness.light,
      primary: PaletteLight.primary,
      onPrimary: PaletteLight.onPrimary,
      primaryContainer: PaletteLight.primaryContainer,
      onPrimaryContainer: PaletteLight.onSurface,
      secondary: PaletteLight.secondary,
      onSecondary: PaletteLight.onSecondary,
      secondaryContainer: PaletteLight.secondaryContainer,
      onSecondaryContainer: PaletteLight.onSurface,
      tertiary: PaletteLight.tertiary,
      onTertiary: PaletteLight.onSurface,
      tertiaryContainer: PaletteLight.tertiaryContainer,
      onTertiaryContainer: PaletteLight.onSurface,
      error: PaletteLight.error,
      onError: PaletteLight.onSurface,
      errorContainer: PaletteLight.errorContainer,
      onErrorContainer: PaletteLight.onSurface,
      surface: PaletteLight.surface,
      onSurface: PaletteLight.onSurface,
      onSurfaceVariant: PaletteLight.neutral,
      surfaceContainerLowest: PaletteBrand.white,
      surfaceContainerLow: PaletteBrand.offWhite,
      surfaceContainer: PaletteBrand.offWhite,
      surfaceContainerHigh: PaletteBrand.lightTeal,
      surfaceContainerHighest: PaletteBrand.border,
      outline: PaletteLight.neutral,
      outlineVariant: PaletteLight.border,
      inverseSurface: PaletteBrand.darkNavy,
      onInverseSurface: PaletteBrand.white,
      inversePrimary: PaletteBrand.teal,
      shadow: PaletteBrand.navy,
      scrim: PaletteBrand.darkNavy,
      surfaceTint: Colors.transparent,
    ),
    PaletteLight.background,
    PaletteLight.border,
  );

  static ThemeData get dark => _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: PaletteDark.primary,
      onPrimary: PaletteDark.onPrimary,
      primaryContainer: PaletteDark.primaryContainer,
      onPrimaryContainer: PaletteDark.onSurface,
      secondary: PaletteDark.secondary,
      onSecondary: PaletteDark.onSecondary,
      secondaryContainer: PaletteDark.secondaryContainer,
      onSecondaryContainer: PaletteDark.onSurface,
      tertiary: PaletteDark.tertiary,
      onTertiary: PaletteDark.onPrimary,
      tertiaryContainer: PaletteDark.tertiaryContainer,
      onTertiaryContainer: PaletteDark.onSurface,
      error: PaletteDark.error,
      onError: PaletteDark.onPrimary,
      errorContainer: PaletteDark.errorContainer,
      onErrorContainer: PaletteDark.onSurface,
      surface: PaletteDark.surface,
      onSurface: PaletteDark.onSurface,
      onSurfaceVariant: PaletteDark.neutral,
      surfaceContainerLowest: PaletteBrand.darkNavy,
      surfaceContainerLow: PaletteDark.background,
      surfaceContainer: PaletteDark.surface,
      surfaceContainerHigh: PaletteDark.primaryContainer,
      surfaceContainerHighest: PaletteDark.border,
      outline: PaletteDark.neutral,
      outlineVariant: PaletteDark.border,
      inverseSurface: PaletteBrand.offWhite,
      onInverseSurface: PaletteBrand.navy,
      inversePrimary: PaletteBrand.teal,
      shadow: Colors.black,
      scrim: Colors.black,
      surfaceTint: Colors.transparent,
    ),
    PaletteDark.background,
    PaletteDark.border,
  );

  static TextTheme _text(Color ink, Color muted) {
    TextStyle h(double size, FontWeight w, {double ls = -0.2}) => TextStyle(
      fontFamily: heading,
      fontSize: size,
      fontWeight: w,
      letterSpacing: ls,
      color: ink,
      height: 1.2,
    );
    TextStyle b(double size, FontWeight w, {Color? c, double h = 1.45}) =>
        TextStyle(
          fontFamily: body,
          fontSize: size,
          fontWeight: w,
          color: c ?? ink,
          height: h,
        );
    return TextTheme(
      displayLarge: h(52, FontWeight.w800, ls: -1),
      displayMedium: h(42, FontWeight.w800, ls: -0.8),
      displaySmall: h(34, FontWeight.w800, ls: -0.6),
      headlineLarge: h(30, FontWeight.w800, ls: -0.5),
      headlineMedium: h(26, FontWeight.w700, ls: -0.4),
      headlineSmall: h(22, FontWeight.w700, ls: -0.3),
      titleLarge: h(20, FontWeight.w700),
      titleMedium: h(16, FontWeight.w700, ls: 0),
      titleSmall: h(14, FontWeight.w700, ls: 0),
      bodyLarge: b(16, FontWeight.w400),
      bodyMedium: b(14, FontWeight.w400),
      bodySmall: b(12.5, FontWeight.w400, c: muted),
      labelLarge: TextStyle(
        fontFamily: heading,
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      labelMedium: b(12.5, FontWeight.w500, h: 1.3),
      labelSmall: b(11.5, FontWeight.w500, c: muted, h: 1.3),
    );
  }

  static ThemeData _build(ColorScheme s, Color background, Color border) {
    final light = s.brightness == Brightness.light;
    final text = _text(s.onSurface, s.onSurfaceVariant);
    final link = light ? PaletteBrand.navy : PaletteBrand.teal;
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: border),
    );
    final pill = WidgetStatePropertyAll<OutlinedBorder>(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    );
    const buttonPadding = WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 22, vertical: 14),
    );
    final labelStyle = WidgetStatePropertyAll(text.labelLarge);
    OutlineInputBorder field(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(fieldRadius),
      borderSide: BorderSide(color: c, width: w),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: s,
      fontFamily: body,
      textTheme: text,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: border,
      dividerTheme: DividerThemeData(color: border, space: 1, thickness: 1),
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: s.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: s.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: s.shadow.withValues(alpha: 0.06),
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: rounded,
        clipBehavior: Clip.antiAlias,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: s.primary,
        titleTextStyle: text.titleMedium,
        subtitleTextStyle: text.bodySmall,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      iconTheme: IconThemeData(color: s.onSurface),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          shape: pill,
          padding: buttonPadding,
          textStyle: labelStyle,
          minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith(
            (st) => st.contains(WidgetState.disabled) ? border : s.primary,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (st) => st.contains(WidgetState.disabled)
                ? s.onSurfaceVariant
                : s.onPrimary,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          shape: pill,
          padding: buttonPadding,
          textStyle: labelStyle,
          minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
          foregroundColor: WidgetStatePropertyAll(s.onSurface),
          side: WidgetStateProperty.resolveWith(
            (st) => BorderSide(
              color: st.contains(WidgetState.disabled) ? border : s.primary,
              width: 1.6,
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          shape: pill,
          textStyle: labelStyle,
          foregroundColor: WidgetStateProperty.resolveWith(
            (st) =>
                st.contains(WidgetState.disabled) ? s.onSurfaceVariant : link,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith(
            (st) => st.contains(WidgetState.disabled)
                ? s.onSurfaceVariant.withValues(alpha: 0.5)
                : s.onSurface,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: s.primary,
        foregroundColor: s.onPrimary,
        elevation: 2,
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: s.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: field(border),
        enabledBorder: field(border),
        focusedBorder: field(s.primary, 2),
        errorBorder: field(s.error, 1.5),
        focusedErrorBorder: field(s.error, 2),
        disabledBorder: field(border.withValues(alpha: 0.6)),
        labelStyle: text.bodyMedium?.copyWith(color: s.onSurfaceVariant),
        floatingLabelStyle: text.bodyMedium?.copyWith(
          color: s.onSurface,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: text.bodyMedium?.copyWith(color: s.onSurfaceVariant),
        helperStyle: text.bodySmall,
        // Alert text stays readable: navy/white, the coral border marks it.
        errorStyle: text.bodySmall?.copyWith(
          color: s.onSurface,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: s.onSurfaceVariant,
        suffixIconColor: s.onSurfaceVariant,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: s.surface,
        selectedColor: s.primaryContainer,
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: text.labelMedium,
        iconTheme: IconThemeData(color: s.primary, size: 18),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: s.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: s.primaryContainer,
        indicatorShape: const StadiumBorder(),
        iconTheme: WidgetStateProperty.resolveWith(
          (st) => IconThemeData(
            color: st.contains(WidgetState.selected)
                ? s.onSurface
                : s.onSurfaceVariant,
            size: 24,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (st) => text.labelMedium?.copyWith(
            fontFamily: heading,
            fontWeight: st.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
            color: st.contains(WidgetState.selected)
                ? s.onSurface
                : s.onSurfaceVariant,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(text.labelMedium),
          side: WidgetStatePropertyAll(BorderSide(color: border)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (st) => st.contains(WidgetState.selected)
                ? s.primaryContainer
                : s.surface,
          ),
          foregroundColor: WidgetStatePropertyAll(s.onSurface),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected)
              ? PaletteBrand.white
              : s.onSurfaceVariant,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected) ? s.primary : border,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected) ? s.primary : null,
        ),
        checkColor: WidgetStatePropertyAll(s.onPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: s.primary,
        linearTrackColor: s.primaryContainer,
        circularTrackColor: s.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: s.primary,
        inactiveTrackColor: s.primaryContainer,
        thumbColor: s.primary,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: PaletteBrand.darkNavy,
        contentTextStyle: text.bodyMedium?.copyWith(color: PaletteBrand.white),
        actionTextColor: PaletteBrand.teal,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: s.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: s.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        dragHandleColor: border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: s.onSurface,
        unselectedLabelColor: s.onSurfaceVariant,
        indicatorColor: s.primary,
        labelStyle: text.labelLarge,
        dividerColor: border,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: PaletteBrand.darkNavy,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: text.bodySmall?.copyWith(color: PaletteBrand.white),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: s.onSurface,
        collapsedIconColor: s.onSurfaceVariant,
      ),
    );
  }
}

/// Brand gradients: teal -> navy for the voice/hero treatment, teal -> lime
/// for progress. Used sparingly.
abstract final class BrandGradients {
  static const voice = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [PaletteBrand.teal, PaletteBrand.navy],
  );
  static const progress = LinearGradient(
    colors: [PaletteBrand.teal, PaletteBrand.lime],
  );
}
