import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/app_font.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/app/theme/app_tokens.dart';
import 'package:university_messenger/app/theme/custom_theme.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';

class AppTheme {
  const AppTheme._();

  static const _navy = Color(0xFF153B61);
  static const _controlRadius = AppRadius.control;
  static shadcn.Typography _typography(AppFont font) => shadcn.Typography.geist(
    sans: TextStyle(fontFamily: font.family),
    h1: const TextStyle(
      fontSize: 36,
      fontWeight: FontWeight.w800,
      height: 1.15,
      letterSpacing: -0.8,
    ),
    h2: const TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      height: 1.2,
      letterSpacing: -0.35,
    ),
    p: const TextStyle(fontSize: 16, height: 1.55),
  );

  static final _designs =
      <(ThemePreset, Brightness, AppFont), shadcn.ThemeData>{};
  static final _materialThemes =
      <(ThemePreset, Brightness, AppFont), ThemeData>{};

  static shadcn.ThemeData design(
    ThemePreset preset,
    Brightness brightness, {
    CustomThemePalette? custom,
    AppFont font = AppFont.vazirmatn,
  }) {
    if (preset == ThemePreset.custom) {
      final palette =
          custom ??
          CustomThemePalette.fromScheme(
            _paletteFor(ThemePreset.classic, brightness).toScheme(brightness),
          );
      return designCustom(palette.forBrightness(brightness), font: font);
    }
    return _designs.putIfAbsent((preset, brightness, font), () {
      final colors = _paletteFor(preset, brightness).toScheme(brightness);
      return shadcn.ThemeData(
        colorScheme: colors,
        radius: _controlRadius / 12, // shadcn's medium radius uses a 12dp base.
        typography: _typography(font),
      );
    });
  }

  static ThemeData material(
    ThemePreset preset,
    Brightness brightness, {
    CustomThemePalette? custom,
    AppFont font = AppFont.vazirmatn,
  }) {
    if (preset == ThemePreset.custom) {
      final palette =
          custom ??
          CustomThemePalette.fromScheme(
            _paletteFor(ThemePreset.classic, brightness).toScheme(brightness),
          );
      return materialCustom(
        palette.forBrightness(brightness),
        font: font,
      );
    }
    return _materialThemes.putIfAbsent(
      (preset, brightness, font),
      () => _material(design(preset, brightness, font: font), preset),
    );
  }

  static shadcn.ThemeData designCustom(
    CustomThemePalette palette, {
    AppFont font = AppFont.vazirmatn,
  }) {
    final brightness = palette.brightness;
    final base = brightness == Brightness.dark
        ? shadcn.ColorSchemes.darkSlate
        : shadcn.ColorSchemes.lightSlate;
    final colors = base.copyWith(
      background: () => palette.background,
      foreground: () => palette.foreground,
      card: () => palette.surface,
      cardForeground: () => palette.foreground,
      popover: () => palette.surface,
      popoverForeground: () => palette.foreground,
      primary: () => palette.primary,
      primaryForeground: () => palette.onPrimary,
      secondary: () => palette.secondary,
      secondaryForeground: () => palette.foreground,
      muted: () => palette.secondary,
      mutedForeground: () => palette.mutedForeground,
      accent: () => palette.accent,
      accentForeground: () => palette.onAccent,
      destructive: () => palette.destructive,
      destructiveForeground: () => palette.onDestructive,
      border: () => palette.border,
      input: () => palette.border,
      ring: () => palette.primary,
    );
    return shadcn.ThemeData(
      colorScheme: colors,
      radius: _controlRadius / 12,
      typography: _typography(font),
    );
  }

  static ThemeData materialCustom(
    CustomThemePalette palette, {
    AppFont font = AppFont.vazirmatn,
  }) => _material(designCustom(palette, font: font), ThemePreset.custom);

  // Native navigation, pickers and scrolling chrome share the shadcn palette.
  static ThemeData _material(shadcn.ThemeData design, ThemePreset preset) {
    final colors = design.colorScheme;
    final brightness = colors.brightness;
    final isDark = brightness == Brightness.dark;
    final classic = preset == ThemePreset.classic;
    final custom = preset == ThemePreset.custom;
    final controlRadius = design.borderRadiusMd;
    final seed = ColorScheme.fromSeed(
      seedColor: colors.primary,
      brightness: brightness,
      surface: colors.background,
    );
    final scheme = seed.copyWith(
      primary: colors.primary,
      onPrimary: colors.primaryForeground,
      primaryContainer: colors.accent,
      onPrimaryContainer: colors.accentForeground,
      secondary: classic
          ? (isDark ? const Color(0xFFADCBE5) : _navy)
          : custom
          ? colors.accent
          : colors.primary,
      onSecondary: classic
          ? (isDark ? const Color(0xFF17324A) : Colors.white)
          : custom
          ? colors.accentForeground
          : colors.primaryForeground,
      secondaryContainer: colors.muted,
      onSecondaryContainer: colors.foreground,
      surfaceContainerLowest: colors.background,
      surfaceContainer: colors.card,
      surfaceContainerHigh: colors.muted,
      surfaceTint: colors.primary,
      onSurface: colors.foreground,
      onSurfaceVariant: colors.mutedForeground,
      error: colors.destructive,
      onError: custom ? colors.destructiveForeground : _onDestructive(isDark),
      surfaceContainerLow: colors.card,
      surfaceContainerHighest: colors.muted,
      outlineVariant: colors.border,
    );
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: design.typography.sans.fontFamily,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
    );
    final textTheme = base.textTheme.copyWith(
      displaySmall: base.textTheme.displaySmall?.merge(design.typography.h1),
      headlineMedium: base.textTheme.headlineMedium?.merge(
        design.typography.h2,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: base.textTheme.bodyLarge?.merge(design.typography.p),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.5),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    );
    final popoverShape = RoundedRectangleBorder(
      borderRadius: controlRadius,
      side: BorderSide(color: colors.border),
    );
    return base.copyWith(
      textTheme: textTheme,
      extensions: [
        AppTokens(
          preset: preset,
          heroBlue: classic && isDark
              ? const Color(0xFF0D4775)
              : isDark
              ? colors.accent
              : colors.primary,
          navy: classic
              ? (isDark ? const Color(0xFF8ABBE0) : _navy)
              : colors.primary,
          success: isDark ? const Color(0xFF72D6A1) : const Color(0xFF16885A),
          warning: isDark ? const Color(0xFFFFD18A) : const Color(0xFF9A5B00),
          infoSurface: colors.accent,
          radius: AppRadius.surface,
          pagePadding: AppSpacing.page,
        ),
      ],
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: 0.24),
        selectionHandleColor: scheme.primary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
        ),
        border: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, AppSizes.button),
          shape: RoundedRectangleBorder(borderRadius: controlRadius),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, AppSizes.button),
          shape: RoundedRectangleBorder(borderRadius: controlRadius),
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, AppSizes.button),
          shape: RoundedRectangleBorder(borderRadius: controlRadius),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: colors.popover,
        headerForegroundColor: colors.popoverForeground,
        surfaceTintColor: Colors.transparent,
        dividerColor: colors.border,
        shape: popoverShape,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.popover,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colors.popoverForeground,
        ),
        actionTextColor: colors.primary,
        closeIconColor: colors.popoverForeground,
        shape: popoverShape,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}

Color _destructive(bool dark) =>
    dark ? const Color(0xFFFFB4AB) : const Color(0xFFBA1A1A);

Color _onDestructive(bool dark) =>
    dark ? const Color(0xFF410002) : Colors.white;

class _Palette {
  const _Palette({
    required this.background,
    required this.card,
    required this.foreground,
    required this.mutedForeground,
    required this.primary,
    this.onPrimary = Colors.white,
    required this.accent,
  });

  final Color background;
  final Color card;
  final Color foreground;
  final Color mutedForeground;
  final Color primary;
  final Color onPrimary;
  final Color accent;

  shadcn.ColorScheme toScheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final base = dark
        ? shadcn.ColorSchemes.darkSlate
        : shadcn.ColorSchemes.lightSlate;
    // Preserve exact values when a built-in palette is saved as custom ARGB.
    Color blend(double t) => Color(Color.lerp(card, foreground, t)!.toARGB32());
    final muted = blend(dark ? 0.075 : 0.065);
    final border = blend(dark ? 0.14 : 0.11);
    return base.copyWith(
      background: () => background,
      foreground: () => foreground,
      card: () => card,
      cardForeground: () => foreground,
      popover: () => card,
      popoverForeground: () => foreground,
      primary: () => primary,
      primaryForeground: () => onPrimary,
      secondary: () => muted,
      secondaryForeground: () => foreground,
      muted: () => muted,
      mutedForeground: () => mutedForeground,
      accent: () => accent,
      accentForeground: () => foreground,
      destructive: () => _destructive(dark),
      destructiveForeground: () => _onDestructive(dark),
      border: () => border,
      input: () => border,
      ring: () => primary,
    );
  }
}

_Palette _paletteFor(ThemePreset preset, Brightness brightness) =>
    switch ((preset, brightness)) {
      (ThemePreset.classic, Brightness.light) => const _Palette(
        background: Color(0xFFF1F5FC),
        card: Color(0xFFFFFFFF),
        foreground: Color(0xFF12203B),
        mutedForeground: Color(0xFF51627D),
        primary: Color(0xFF255AD7),
        accent: Color(0xFFD6E6FF),
      ),
      (ThemePreset.classic, Brightness.dark) => const _Palette(
        background: Color(0xFF0C1220),
        card: Color(0xFF171F32),
        foreground: Color(0xFFE9F1FF),
        mutedForeground: Color(0xFFA6B6D1),
        primary: Color(0xFF92B9FF),
        onPrimary: Color(0xFF0D2450),
        accent: Color(0xFF203F72),
      ),
      (ThemePreset.iris, Brightness.light) => const _Palette(
        background: Color(0xFFF5F2FF),
        card: Color(0xFFFFFEFF),
        foreground: Color(0xFF251C44),
        mutedForeground: Color(0xFF62577F),
        primary: Color(0xFF6F38D5),
        accent: Color(0xFFE6DAFF),
      ),
      (ThemePreset.iris, Brightness.dark) => const _Palette(
        background: Color(0xFF141023),
        card: Color(0xFF211B35),
        foreground: Color(0xFFF4EEFF),
        mutedForeground: Color(0xFFC2B4DD),
        primary: Color(0xFFC9ACFF),
        onPrimary: Color(0xFF301457),
        accent: Color(0xFF493276),
      ),
      (ThemePreset.telegramLight, Brightness.light) ||
      (ThemePreset.telegramDark, Brightness.light) => const _Palette(
        background: Color(0xFFF7FAFC),
        card: Color(0xFFFFFFFF),
        foreground: Color(0xFF112637),
        mutedForeground: Color(0xFF506577),
        primary: Color(0xFF086DAD),
        accent: Color(0xFFD8EEFF),
      ),
      (ThemePreset.telegramLight, Brightness.dark) ||
      (ThemePreset.telegramDark, Brightness.dark) => const _Palette(
        background: Color(0xFF0E1621),
        card: Color(0xFF17212B),
        foreground: Color(0xFFF1F7FE),
        mutedForeground: Color(0xFFA2B9CF),
        primary: Color(0xFF6ABDF9),
        onPrimary: Color(0xFF0B2133),
        accent: Color(0xFF234666),
      ),
      (ThemePreset.oledDark, Brightness.light) ||
      (ThemePreset.oledLight, Brightness.light) => const _Palette(
        background: Color(0xFFFFFFFF),
        card: Color(0xFFF5F7FB),
        foreground: Color(0xFF10131B),
        mutedForeground: Color(0xFF4B586D),
        primary: Color(0xFF192031),
        accent: Color(0xFFDCE2ED),
      ),
      (ThemePreset.oledDark, Brightness.dark) ||
      (ThemePreset.oledLight, Brightness.dark) => const _Palette(
        background: Color(0xFF000000),
        card: Color(0xFF101113),
        foreground: Color(0xFFF9FCFF),
        mutedForeground: Color(0xFFA7ADB7),
        primary: Color(0xFFBDF969),
        onPrimary: Color(0xFF132000),
        accent: Color(0xFF263D12),
      ),
      (ThemePreset.grayTones, Brightness.light) => const _Palette(
        background: Color(0xFFF1F1F1),
        card: Color(0xFFFDFDFD),
        foreground: Color(0xFF212121),
        mutedForeground: Color(0xFF555555),
        primary: Color(0xFF4A4A4A),
        accent: Color(0xFFDEDEDE),
      ),
      (ThemePreset.grayTones, Brightness.dark) => const _Palette(
        background: Color(0xFF131313),
        card: Color(0xFF212121),
        foreground: Color(0xFFF5F5F5),
        mutedForeground: Color(0xFFB9B9B9),
        primary: Color(0xFFDADADA),
        onPrimary: Color(0xFF181818),
        accent: Color(0xFF393939),
      ),
      (ThemePreset.crimsonRose, Brightness.light) => const _Palette(
        background: Color(0xFFFFF1F5),
        card: Color(0xFFFFFBFD),
        foreground: Color(0xFF38152B),
        mutedForeground: Color(0xFF78475C),
        primary: Color(0xFFB41458),
        accent: Color(0xFFFFCFE1),
      ),
      (ThemePreset.crimsonRose, Brightness.dark) => const _Palette(
        background: Color(0xFF200F1C),
        card: Color(0xFF31192B),
        foreground: Color(0xFFFFEAF4),
        mutedForeground: Color(0xFFE1AFC7),
        primary: Color(0xFFFF8EB5),
        onPrimary: Color(0xFF430D26),
        accent: Color(0xFF672047),
      ),
      (ThemePreset.autumn, Brightness.light) => const _Palette(
        background: Color(0xFFFFF5E8),
        card: Color(0xFFFFFDF9),
        foreground: Color(0xFF391F19),
        mutedForeground: Color(0xFF734E40),
        primary: Color(0xFFAF401B),
        accent: Color(0xFFFFDBAC),
      ),
      (ThemePreset.autumn, Brightness.dark) => const _Palette(
        background: Color(0xFF201510),
        card: Color(0xFF312019),
        foreground: Color(0xFFFFF0DC),
        mutedForeground: Color(0xFFDAB59F),
        primary: Color(0xFFFFA167),
        onPrimary: Color(0xFF3D1407),
        accent: Color(0xFF62341C),
      ),
      (ThemePreset.spring, Brightness.light) => const _Palette(
        background: Color(0xFFEEF9F1),
        card: Color(0xFFFBFFFC),
        foreground: Color(0xFF123728),
        mutedForeground: Color(0xFF406453),
        primary: Color(0xFF007452),
        accent: Color(0xFFC3F3D6),
      ),
      (ThemePreset.spring, Brightness.dark) => const _Palette(
        background: Color(0xFF091D19),
        card: Color(0xFF112E27),
        foreground: Color(0xFFE3FFF5),
        mutedForeground: Color(0xFFA1D0BA),
        primary: Color(0xFF59E1A8),
        onPrimary: Color(0xFF063328),
        accent: Color(0xFF104F3E),
      ),
      (ThemePreset.summer, Brightness.light) => const _Palette(
        background: Color(0xFFEBF9FF),
        card: Color(0xFFFEFFFF),
        foreground: Color(0xFF0A3048),
        mutedForeground: Color(0xFF3F6175),
        primary: Color(0xFF006C96),
        accent: Color(0xFFBDEFF8),
      ),
      (ThemePreset.summer, Brightness.dark) => const _Palette(
        background: Color(0xFF071927),
        card: Color(0xFF102A3D),
        foreground: Color(0xFFE0F9FF),
        mutedForeground: Color(0xFF9DCBD9),
        primary: Color(0xFF51DEF5),
        onPrimary: Color(0xFF042D38),
        accent: Color(0xFF104962),
      ),
      (ThemePreset.custom, _) => throw StateError('Custom has its own palette'),
    };
