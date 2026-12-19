import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Palette and theme overrides for session restoration and account status.
///
/// The brand panel is always dark navy; the form side follows the app's
/// light/dark mode.
class AuthTheme extends StatelessWidget {
  const AuthTheme({required this.child, super.key});

  static const navy = Color(0xFF0F2744);
  static const navyMid = Color(0xFF16406F);
  static const accent = Color(0xFF3B8BEB);
  static const brandText = Color(0xFFDCE7F2);
  static const brandMuted = Color(0xFF9DB4CC);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final design = shadcn.Theme.of(context);
    final workspace = dark ? const Color(0xFF0E1824) : const Color(0xFFF5F8FC);
    final card = dark ? const Color(0xFF162638) : Colors.white;
    final text = dark ? const Color(0xFFF0F5FC) : const Color(0xFF0F1F33);
    final subtle = dark ? const Color(0xFFB3C5D8) : const Color(0xFF56677C);
    final blue = dark ? const Color(0xFFA4CFF8) : const Color(0xFF1F5FB4);
    final onBlue = dark ? navy : Colors.white;
    final tint = dark ? const Color(0xFF223A53) : const Color(0xFFEAF1FB);
    final border = dark ? const Color(0xFF2F4962) : const Color(0xFFD5E0EE);
    // Form borders keep a 3:1 contrast against the field surface.
    final inputBorder = dark
        ? const Color(0xFF627D98)
        : const Color(0xFF7F93AA);
    final scheme = theme.colorScheme.copyWith(
      surface: workspace,
      surfaceContainerLow: card,
      surfaceContainerHigh: tint,
      onSurface: text,
      onSurfaceVariant: subtle,
      primary: blue,
      onPrimary: onBlue,
      primaryContainer: tint,
      onPrimaryContainer: blue,
      outline: inputBorder,
      outlineVariant: border,
    );

    return Theme(
      data: theme.copyWith(
        colorScheme: scheme,
        scaffoldBackgroundColor: workspace,
        textTheme: theme.textTheme.apply(bodyColor: text, displayColor: text),
        dividerTheme: DividerThemeData(color: border),
        progressIndicatorTheme: ProgressIndicatorThemeData(color: blue),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: blue,
          selectionHandleColor: blue,
          selectionColor: blue.withValues(alpha: 0.24),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: theme.outlinedButtonTheme.style?.copyWith(
            side: WidgetStatePropertyAll(BorderSide(color: inputBorder)),
          ),
        ),
      ),
      child: shadcn.Theme(
        data: design.copyWith(
          colorScheme: () => design.colorScheme.copyWith(
            background: () => workspace,
            card: () => card,
            cardForeground: () => text,
            popover: () => card,
            popoverForeground: () => text,
            foreground: () => text,
            muted: () => tint,
            mutedForeground: () => subtle,
            secondary: () => tint,
            secondaryForeground: () => text,
            primary: () => blue,
            primaryForeground: () => onBlue,
            accent: () => tint,
            accentForeground: () => blue,
            border: () => inputBorder,
            input: () => border,
            ring: () => blue,
          ),
        ),
        child: shadcn.ComponentTheme(
          // Auth uses the app's popover layer for selects on touch and desktop.
          data: const shadcn.SelectTheme(adaptiveOverlay: false),
          child: child,
        ),
      ),
    );
  }
}
