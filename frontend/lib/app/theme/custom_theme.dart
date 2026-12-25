import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Editable color roles of the experimental custom theme. They cover every
/// semantic role used by the shadcn and Material schemes (plus the chat
/// bubbles, which derive from accent/surface/foreground).
enum CustomThemeColor {
  primary,
  onPrimary,
  accent,
  onAccent,
  background,
  surface,
  secondary,
  foreground,
  mutedForeground,
  border,
  destructive,
  onDestructive,
}

/// A complete, self-contained color palette for [ThemePreset.custom].
@immutable
class CustomThemePalette {
  const CustomThemePalette({
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.background,
    required this.surface,
    required this.secondary,
    required this.foreground,
    required this.mutedForeground,
    required this.border,
    required this.destructive,
    required this.onDestructive,
  });

  factory CustomThemePalette.fromScheme(shadcn.ColorScheme colors) =>
      CustomThemePalette(
        primary: colors.primary,
        onPrimary: colors.primaryForeground,
        accent: colors.accent,
        onAccent: colors.accentForeground,
        background: colors.background,
        surface: colors.card,
        secondary: colors.muted,
        foreground: colors.foreground,
        mutedForeground: colors.mutedForeground,
        border: colors.border,
        destructive: colors.destructive,
        onDestructive: colors.destructiveForeground,
      );

  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color onAccent;
  final Color background;
  final Color surface;
  final Color secondary;
  final Color foreground;
  final Color mutedForeground;
  final Color border;
  final Color destructive;
  final Color onDestructive;

  /// A custom theme carries its own light/dark character, derived from how
  /// light or dark its background is.
  Brightness get brightness => ThemeData.estimateBrightnessForColor(background);

  /// Keeps the saved exact palette for its own brightness and derives a
  /// matching light or dark counterpart from its primary color otherwise.
  CustomThemePalette forBrightness(Brightness target) {
    if (brightness == target) return this;
    final scheme = ColorScheme.fromSeed(seedColor: primary, brightness: target);
    return CustomThemePalette(
      primary: scheme.primary,
      onPrimary: scheme.onPrimary,
      accent: scheme.primaryContainer,
      onAccent: scheme.onPrimaryContainer,
      background: scheme.surface,
      surface: scheme.surfaceContainerLow,
      secondary: scheme.surfaceContainerHighest,
      foreground: scheme.onSurface,
      mutedForeground: scheme.onSurfaceVariant,
      border: scheme.outlineVariant,
      destructive: scheme.error,
      onDestructive: scheme.onError,
    );
  }

  Color colorFor(CustomThemeColor role) => switch (role) {
    CustomThemeColor.primary => primary,
    CustomThemeColor.onPrimary => onPrimary,
    CustomThemeColor.accent => accent,
    CustomThemeColor.onAccent => onAccent,
    CustomThemeColor.background => background,
    CustomThemeColor.surface => surface,
    CustomThemeColor.secondary => secondary,
    CustomThemeColor.foreground => foreground,
    CustomThemeColor.mutedForeground => mutedForeground,
    CustomThemeColor.border => border,
    CustomThemeColor.destructive => destructive,
    CustomThemeColor.onDestructive => onDestructive,
  };

  CustomThemePalette withColor(CustomThemeColor role, Color color) =>
      switch (role) {
        CustomThemeColor.primary => copyWith(primary: color),
        CustomThemeColor.onPrimary => copyWith(onPrimary: color),
        CustomThemeColor.accent => copyWith(accent: color),
        CustomThemeColor.onAccent => copyWith(onAccent: color),
        CustomThemeColor.background => copyWith(background: color),
        CustomThemeColor.surface => copyWith(surface: color),
        CustomThemeColor.secondary => copyWith(secondary: color),
        CustomThemeColor.foreground => copyWith(foreground: color),
        CustomThemeColor.mutedForeground => copyWith(
          mutedForeground: color,
        ),
        CustomThemeColor.border => copyWith(border: color),
        CustomThemeColor.destructive => copyWith(destructive: color),
        CustomThemeColor.onDestructive => copyWith(onDestructive: color),
      };

  CustomThemePalette copyWith({
    Color? primary,
    Color? onPrimary,
    Color? accent,
    Color? onAccent,
    Color? background,
    Color? surface,
    Color? secondary,
    Color? foreground,
    Color? mutedForeground,
    Color? border,
    Color? destructive,
    Color? onDestructive,
  }) => CustomThemePalette(
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    background: background ?? this.background,
    surface: surface ?? this.surface,
    secondary: secondary ?? this.secondary,
    foreground: foreground ?? this.foreground,
    mutedForeground: mutedForeground ?? this.mutedForeground,
    border: border ?? this.border,
    destructive: destructive ?? this.destructive,
    onDestructive: onDestructive ?? this.onDestructive,
  );

  Map<String, String> toJson() => {
    for (final role in CustomThemeColor.values)
      role.name: colorToHex(colorFor(role)),
  };

  String encode() => jsonEncode(toJson());

  static CustomThemePalette? decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final values = <CustomThemeColor, Color>{};
      for (final role in CustomThemeColor.values) {
        final color = colorFromHex(decoded[role.name]?.toString());
        if (color == null) return null;
        values[role] = color;
      }
      return CustomThemePalette(
        primary: values[CustomThemeColor.primary]!,
        onPrimary: values[CustomThemeColor.onPrimary]!,
        accent: values[CustomThemeColor.accent]!,
        onAccent: values[CustomThemeColor.onAccent]!,
        background: values[CustomThemeColor.background]!,
        surface: values[CustomThemeColor.surface]!,
        secondary: values[CustomThemeColor.secondary]!,
        foreground: values[CustomThemeColor.foreground]!,
        mutedForeground: values[CustomThemeColor.mutedForeground]!,
        border: values[CustomThemeColor.border]!,
        destructive: values[CustomThemeColor.destructive]!,
        onDestructive: values[CustomThemeColor.onDestructive]!,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is CustomThemePalette &&
      other.primary == primary &&
      other.onPrimary == onPrimary &&
      other.accent == accent &&
      other.onAccent == onAccent &&
      other.background == background &&
      other.surface == surface &&
      other.secondary == secondary &&
      other.foreground == foreground &&
      other.mutedForeground == mutedForeground &&
      other.border == border &&
      other.destructive == destructive &&
      other.onDestructive == onDestructive;

  @override
  int get hashCode => Object.hash(
    primary,
    onPrimary,
    accent,
    onAccent,
    background,
    surface,
    secondary,
    foreground,
    mutedForeground,
    border,
    destructive,
    onDestructive,
  );
}

String colorToHex(Color color) =>
    color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();

Color? colorFromHex(String? value) {
  final parsed = int.tryParse(value?.trim() ?? '', radix: 16);
  return parsed == null ? null : Color(parsed);
}
