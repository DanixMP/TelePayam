import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/app_font.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/app/theme/app_tokens.dart';
import 'package:university_messenger/app/theme/custom_theme.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';

class AppTheme {
  const AppTheme._();

  static const _blue = Color(0xFF3390EC);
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
      return designCustom(
        custom ??
            CustomThemePalette.fromScheme(
              _classic(preset.fixedBrightness ?? brightness),
            ),
        font: font,
      );
    }
    final resolved = preset.fixedBrightness ?? brightness;
    return _designs.putIfAbsent((preset, resolved, font), () {
      final colors = preset == ThemePreset.classic
          ? _classic(resolved)
          : _paletteFor(preset, resolved).toScheme(resolved);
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
      return materialCustom(
        custom ??
            CustomThemePalette.fromScheme(
              _classic(preset.fixedBrightness ?? brightness),
            ),
        font: font,
      );
    }
    final resolved = preset.fixedBrightness ?? brightness;
    return _materialThemes.putIfAbsent((
      preset,
      resolved,
      font,
    ), () => _material(design(preset, resolved, font: font), preset));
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

  static shadcn.ColorScheme _classic(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final base = isDark
        ? shadcn.ColorSchemes.darkSlate
        : shadcn.ColorSchemes.lightSlate;
    final primary = isDark ? const Color(0xFF6AB2F2) : _blue;
    final card = isDark ? const Color(0xFF17212B) : Colors.white;
    final muted = isDark ? const Color(0xFF1F2B37) : const Color(0xFFF1F3F4);
    final border = isDark ? const Color(0xFF0B121A) : const Color(0xFFE7E8EC);
    final accent = isDark ? const Color(0xFF1C2A3A) : const Color(0xFFE8F2FD);
    final accentForeground = isDark ? const Color(0xFFCBE5FA) : _navy;

    return base.copyWith(
      background: () => isDark ? const Color(0xFF0E1621) : Colors.white,
      card: () => card,
      popover: () => card,
      primary: () => primary,
      primaryForeground: () => isDark ? const Color(0xFF0E1621) : Colors.white,
      secondary: () => muted,
      muted: () => muted,
      mutedForeground: () =>
          isDark ? const Color(0xFF708499) : const Color(0xFF707579),
      accent: () => accent,
      accentForeground: () => accentForeground,
      destructive: () => _destructive(isDark),
      destructiveForeground: () => _onDestructive(isDark),
      border: () => border,
      input: () => border,
      ring: () => primary,
    );
  }

  // Native navigation, pickers and scrolling chrome share the shadcn palette.
  static ThemeData _material(shadcn.ThemeData design, ThemePreset preset) {
    final colors = design.colorScheme;
    final brightness = colors.brightness;
    final isDark = brightness == Brightness.dark;
    final classic = preset == ThemePreset.classic;
    final custom = preset == ThemePreset.custom;
    final controlRadius = design.borderRadiusMd;
    final seedColor = switch (preset) {
      ThemePreset.classic => _blue,
      ThemePreset.custom => colors.primary,
      _ => _paletteFor(preset, Brightness.light).primary,
    };
    final seed = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
      surface: colors.background,
    );
    final scheme = seed.copyWith(
      primary: colors.primary,
      onPrimary: colors.primaryForeground,
      primaryContainer: classic ? null : colors.accent,
      onPrimaryContainer: classic ? null : colors.accentForeground,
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
      secondaryContainer: classic ? null : colors.muted,
      onSecondaryContainer: classic ? null : colors.foreground,
      surfaceContainerLowest: classic ? null : colors.background,
      surfaceContainer: classic ? null : colors.card,
      surfaceContainerHigh: classic ? null : colors.muted,
      surfaceTint: classic ? null : colors.primary,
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
    final muted = Color.lerp(card, foreground, dark ? 0.075 : 0.065)!;
    final border = Color.lerp(card, foreground, dark ? 0.14 : 0.11)!;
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

_Palette _paletteFor(ThemePreset preset, Brightness brightness) => switch ((
  preset,
  brightness,
)) {
  (ThemePreset.telegramLight, _) => const _Palette(
    background: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    foreground: Color(0xFF000000),
    mutedForeground: Color(0xFF707579),
    primary: Color(0xFF3390EC),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFE8F2FD),
  ),
  (ThemePreset.telegramDark, _) => const _Palette(
    background: Color(0xFF0E1621),
    card: Color(0xFF17212B),
    foreground: Color(0xFFF5F5F5),
    mutedForeground: Color(0xFF708499),
    primary: Color(0xFF6AB2F2),
    onPrimary: Color(0xFF0E1621),
    accent: Color(0xFF1C2A3A),
  ),
  (ThemePreset.oledDark, _) => const _Palette(
    background: Color(0xFF000000),
    card: Color(0xFF111115),
    foreground: Color(0xFFF1F1F6),
    mutedForeground: Color(0xFFB4B4C2),
    primary: Color(0xFFB7C8F4),
    onPrimary: Color(0xFF101B35),
    accent: Color(0xFF1D263B),
  ),
  (ThemePreset.oledLight, _) => const _Palette(
    background: Colors.white,
    card: Color(0xFFF9FAFD),
    foreground: Color(0xFF101522),
    mutedForeground: Color(0xFF4D576D),
    primary: Color(0xFF364F91),
    accent: Color(0xFFE4EBFB),
  ),
  (ThemePreset.grayTones, Brightness.light) => const _Palette(
    background: Color(0xFFF2F2F2),
    card: Color(0xFFFCFCFC),
    foreground: Color(0xFF1D1D1D),
    mutedForeground: Color(0xFF535353),
    primary: Color(0xFF454545),
    accent: Color(0xFFE1E1E1),
  ),
  (ThemePreset.grayTones, Brightness.dark) => const _Palette(
    background: Color(0xFF191919),
    card: Color(0xFF232323),
    foreground: Color(0xFFF2F2F2),
    mutedForeground: Color(0xFFBDBDBD),
    primary: Color(0xFFD4D4D4),
    onPrimary: Color(0xFF202020),
    accent: Color(0xFF363636),
  ),
  (ThemePreset.crimsonRose, Brightness.light) => const _Palette(
    background: Color(0xFFFFF6F7),
    card: Color(0xFFFFFCFC),
    foreground: Color(0xFF36151F),
    mutedForeground: Color(0xFF784852),
    primary: Color(0xFFA62145),
    accent: Color(0xFFF8D8E2),
  ),
  (ThemePreset.crimsonRose, Brightness.dark) => const _Palette(
    background: Color(0xFF1C1116),
    card: Color(0xFF2A1920),
    foreground: Color(0xFFFFEAF0),
    mutedForeground: Color(0xFFE2AAB8),
    primary: Color(0xFFFF91AE),
    onPrimary: Color(0xFF450D20),
    accent: Color(0xFF4D2031),
  ),
  (ThemePreset.autumn, Brightness.light) => const _Palette(
    background: Color(0xFFFAF3E8),
    card: Color(0xFFFFFBF4),
    foreground: Color(0xFF382518),
    mutedForeground: Color(0xFF74543C),
    primary: Color(0xFF8F411C),
    accent: Color(0xFFF5DDC1),
  ),
  (ThemePreset.autumn, Brightness.dark) => const _Palette(
    background: Color(0xFF1D150E),
    card: Color(0xFF2B2016),
    foreground: Color(0xFFF9E8D5),
    mutedForeground: Color(0xFFDAB896),
    primary: Color(0xFFF3AF76),
    onPrimary: Color(0xFF401A05),
    accent: Color(0xFF4B2F1D),
  ),
  (ThemePreset.spring, Brightness.light) => const _Palette(
    background: Color(0xFFF3F9EE),
    card: Color(0xFFFBFFF8),
    foreground: Color(0xFF1D321F),
    mutedForeground: Color(0xFF4B654B),
    primary: Color(0xFF2C673B),
    accent: Color(0xFFDBEFD5),
  ),
  (ThemePreset.spring, Brightness.dark) => const _Palette(
    background: Color(0xFF111C15),
    card: Color(0xFF192920),
    foreground: Color(0xFFE4F5E2),
    mutedForeground: Color(0xFFAECBAE),
    primary: Color(0xFF9BD39F),
    onPrimary: Color(0xFF12351D),
    accent: Color(0xFF293F31),
  ),
  (ThemePreset.summer, Brightness.light) => const _Palette(
    background: Color(0xFFEFF9FB),
    card: Color(0xFFFAFFFF),
    foreground: Color(0xFF14333D),
    mutedForeground: Color(0xFF426370),
    primary: Color(0xFF07677B),
    accent: Color(0xFFCDEEF2),
  ),
  (ThemePreset.summer, Brightness.dark) => const _Palette(
    background: Color(0xFF0C1A22),
    card: Color(0xFF132731),
    foreground: Color(0xFFE0F6FA),
    mutedForeground: Color(0xFFA4C8D1),
    primary: Color(0xFF82DCE5),
    onPrimary: Color(0xFF07313C),
    accent: Color(0xFF1A3C4A),
  ),
  (ThemePreset.classic, _) => throw StateError('Classic has its own palette'),
  (ThemePreset.custom, _) => throw StateError('Custom has its own palette'),
};
