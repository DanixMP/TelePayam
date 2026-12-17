import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/theme/app_tokens.dart';
import 'package:university_messenger/app/theme/chat_background.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';

class ChatBackdrop extends ConsumerWidget {
  const ChatBackdrop({required this.child, this.background, super.key});

  final Widget child;
  final ChatBackground? background;

  // Authentic Telegram bubble palette.
  static const _telegramLightOutgoing = Color(0xFFEFFDDE);
  static const _telegramLightIncoming = Colors.white;
  static const _telegramLightWallpaper = Color(0xFFDCE7F1);
  static const _telegramDarkOutgoing = Color(0xFF2B5278);
  static const _telegramDarkIncoming = Color(0xFF182533);
  static const _telegramDarkWallpaper = Color(0xFF0E1621);

  /// The default (classic) theme now uses Telegram's look, following the
  /// system brightness; other presets keep their own palettes.
  static ThemePreset _telegramVariant(ThemePreset preset, Brightness b) =>
      preset == ThemePreset.classic
      ? (b == Brightness.dark
            ? ThemePreset.telegramDark
            : ThemePreset.telegramLight)
      : preset;

  static Color bubbleColor(BuildContext context, {required bool mine}) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final preset = theme.extension<AppTokens>()?.preset ?? ThemePreset.classic;
    switch (_telegramVariant(preset, colors.brightness)) {
      case ThemePreset.telegramLight:
        return mine ? _telegramLightOutgoing : _telegramLightIncoming;
      case ThemePreset.telegramDark:
        return mine ? _telegramDarkOutgoing : _telegramDarkIncoming;
      case _:
        break;
    }
    if (mine) return colors.primaryContainer;
    return preset == ThemePreset.classic
        ? colors.surface
        : colors.surfaceContainerLow;
  }

  /// Foreground color that stays legible on top of [bubbleColor].
  static Color bubbleForeground(BuildContext context, {required bool mine}) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final preset = theme.extension<AppTokens>()?.preset ?? ThemePreset.classic;
    switch (_telegramVariant(preset, colors.brightness)) {
      case ThemePreset.telegramLight:
        return Colors.black87;
      case ThemePreset.telegramDark:
        return Colors.white;
      case _:
        break;
    }
    return mine ? colors.onPrimaryContainer : colors.onSurface;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final preset = theme.extension<AppTokens>()?.preset ?? ThemePreset.classic;
    final pattern =
        background ?? ref.watch(settingsControllerProvider).chatBackground;
    final base = switch (_telegramVariant(preset, colors.brightness)) {
      ThemePreset.telegramLight => _telegramLightWallpaper,
      ThemePreset.telegramDark => _telegramDarkWallpaper,
      _ => colors.surface,
    };
    return ColoredBox(
      color: base,
      child: pattern == ChatBackground.plain
          ? child
          : CustomPaint(
              painter: _ChatPattern(
                pattern,
                colors.primary.withValues(alpha: 0.13),
              ),
              isComplex: true,
              child: child,
            ),
    );
  }
}

class _ChatPattern extends CustomPainter {
  const _ChatPattern(this.pattern, this.color);

  final ChatBackground pattern;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final ink = Paint()..color = color;
    switch (pattern) {
      case ChatBackground.plain:
        break;
      case ChatBackground.dots:
        for (var y = 10.0; y < size.height; y += 20) {
          for (var x = 10.0; x < size.width; x += 20) {
            canvas.drawCircle(Offset(x, y), 1.15, ink);
          }
        }
      case ChatBackground.ripples:
        ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1;
        for (var y = -24.0; y < size.height + 24; y += 28) {
          final wave = Path()..moveTo(0, y);
          for (var x = 0.0; x < size.width; x += 96) {
            wave.cubicTo(x + 24, y - 24, x + 72, y + 24, x + 96, y);
          }
          canvas.drawPath(wave, ink);
        }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ChatPattern oldDelegate) =>
      oldDelegate.pattern != pattern || oldDelegate.color != color;
}
