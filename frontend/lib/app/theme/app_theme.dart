import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/app_tokens.dart';

class AppTheme {
  const AppTheme._();

  static const _blue = Color(0xFF1769AA);
  static const _navy = Color(0xFF153B61);
  static const _fontFamily = 'Vazirmatn';
  static const _controlRadius = 14.0;
  static const _typography = shadcn.Typography.geist(
    sans: TextStyle(fontFamily: _fontFamily),
    h1: TextStyle(
      fontSize: 36,
      fontWeight: FontWeight.w800,
      height: 1.15,
      letterSpacing: -0.8,
    ),
    h2: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      height: 1.2,
      letterSpacing: -0.35,
    ),
    p: TextStyle(fontSize: 16, height: 1.55),
  );

  static final shadcnLight = _shadcn(Brightness.light);
  static final shadcnDark = _shadcn(Brightness.dark);
  static final _materialLight = _material(shadcnLight);
  static final _materialDark = _material(shadcnDark);

  static ThemeData light() => _materialLight;
  static ThemeData dark() => _materialDark;

  static shadcn.ThemeData _shadcn(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final base = isDark
        ? shadcn.ColorSchemes.darkSlate
        : shadcn.ColorSchemes.lightSlate;
    final primary = isDark ? const Color(0xFF70BAF2) : _blue;
    final card = isDark ? const Color(0xFF16212C) : Colors.white;
    final muted = isDark ? const Color(0xFF26323E) : const Color(0xFFE8EEF5);
    final border = isDark ? const Color(0xFF3A4855) : const Color(0xFFD7E0E9);
    final accent = isDark ? const Color(0xFF173247) : const Color(0xFFE7F3FC);
    final accentForeground = isDark ? const Color(0xFFCBE5FA) : _navy;

    return shadcn.ThemeData(
      colorScheme: base.copyWith(
        background: () =>
            isDark ? const Color(0xFF111A23) : const Color(0xFFF8FAFD),
        card: () => card,
        popover: () => card,
        primary: () => primary,
        primaryForeground: () =>
            isDark ? const Color(0xFF052A44) : Colors.white,
        secondary: () => muted,
        muted: () => muted,
        mutedForeground: () =>
            isDark ? const Color(0xFFB8C5D3) : const Color(0xFF475569),
        accent: () => accent,
        accentForeground: () => accentForeground,
        destructive: () =>
            isDark ? const Color(0xFFFFB4AB) : const Color(0xFFBA1A1A),
        border: () => border,
        input: () => border,
        ring: () => primary,
      ),
      radius: _controlRadius / 12, // shadcn's medium radius uses a 12dp base.
      typography: _typography,
    );
  }

  // Flutter's Material widgets still provide platform navigation and controls
  // on screens that have not migrated. They use the shadcn palette and font.
  static ThemeData _material(shadcn.ThemeData design) {
    final colors = design.colorScheme;
    final brightness = colors.brightness;
    final isDark = brightness == Brightness.dark;
    final controlRadius = design.borderRadiusMd;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: shadcnLight.colorScheme.primary,
          brightness: brightness,
          surface: colors.background,
        ).copyWith(
          primary: colors.primary,
          onPrimary: colors.primaryForeground,
          secondary: isDark ? const Color(0xFFADCBE5) : _navy,
          onSecondary: isDark ? const Color(0xFF17324A) : Colors.white,
          onSurface: colors.foreground,
          onSurfaceVariant: colors.mutedForeground,
          error: colors.destructive,
          onError: isDark ? const Color(0xFF410002) : Colors.white,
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
    return base.copyWith(
      textTheme: textTheme,
      extensions: [
        AppTokens(
          heroBlue: isDark ? const Color(0xFF0D4775) : colors.primary,
          navy: isDark ? const Color(0xFF8ABBE0) : _navy,
          success: isDark ? const Color(0xFF72D6A1) : const Color(0xFF16885A),
          warning: isDark ? const Color(0xFFFFD18A) : const Color(0xFF9A5B00),
          infoSurface: colors.accent,
          radius: 16,
          pagePadding: 24,
        ),
      ],
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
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
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: controlRadius),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: controlRadius),
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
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
