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

  static Color bubbleColor(BuildContext context, {required bool mine}) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final preset =
        theme.extension<AppTokens>()?.preset ?? ThemePreset.basicBlue;
    if (preset == ThemePreset.professionalBlue) {
      final dark = theme.brightness == Brightness.dark;
      return dark
          ? (mine ? _telegramDarkOutgoing : _telegramDarkIncoming)
          : (mine ? _telegramLightOutgoing : _telegramLightIncoming);
    }
    return mine ? colors.primaryContainer : colors.surfaceContainerLow;
  }

  /// Foreground color that stays legible on top of [bubbleColor].
  static Color bubbleForeground(BuildContext context, {required bool mine}) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final preset =
        theme.extension<AppTokens>()?.preset ?? ThemePreset.basicBlue;
    if (preset == ThemePreset.professionalBlue) {
      return theme.brightness == Brightness.dark
          ? Colors.white
          : Colors.black87;
    }
    return mine ? colors.onPrimaryContainer : colors.onSurface;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final preset =
        theme.extension<AppTokens>()?.preset ?? ThemePreset.basicBlue;
    final pattern =
        background ?? ref.watch(settingsControllerProvider).chatBackground;
    final customBytes = pattern == ChatBackground.custom
        ? ref.watch(customChatBackgroundProvider).valueOrNull
        : null;
    final telegram = preset == ThemePreset.professionalBlue;
    final base = telegram
        ? (theme.brightness == Brightness.dark
              ? _telegramDarkWallpaper
              : _telegramLightWallpaper)
        : colors.surface;
    final Widget content;
    if (pattern == ChatBackground.custom && customBytes != null) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: MemoryImage(customBytes),
            fit: BoxFit.cover,
          ),
        ),
        child: child,
      );
    } else if (pattern == ChatBackground.plain ||
        pattern == ChatBackground.custom) {
      content = child;
    } else {
      content = CustomPaint(
        painter: _ChatPattern(pattern, colors.primary.withValues(alpha: 0.16)),
        isComplex: true,
        child: child,
      );
    }
    return ColoredBox(color: base, child: content);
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
      case ChatBackground.custom:
        break;
      case ChatBackground.stars:
      case ChatBackground.weave:
      case ChatBackground.petals:
      case ChatBackground.honeycomb:
      case ChatBackground.rain:
      case ChatBackground.arches:
        final (tile, width, height) = _motif(pattern);
        ink
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 1.25;
        for (var row = 0; row * height <= size.height + height; row++) {
          final start = row.isEven ? 0.0 : -width / 2;
          for (var x = start; x <= size.width + width; x += width) {
            canvas.save();
            canvas.translate(x, row * height);
            canvas.drawPath(tile, ink);
            canvas.restore();
          }
        }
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

  // One path per repeating tile. Alternate rows are offset by half a tile.
  static (Path, double, double) _motif(ChatBackground pattern) {
    final path = Path();
    switch (pattern) {
      case ChatBackground.stars:
        path
          ..moveTo(0, -8)
          ..quadraticBezierTo(1, -1, 7, 0)
          ..quadraticBezierTo(1, 1, 0, 8)
          ..quadraticBezierTo(-1, 1, -7, 0)
          ..quadraticBezierTo(-1, -1, 0, -8)
          ..close()
          ..addOval(Rect.fromCircle(center: const Offset(17, 10), radius: 1))
          ..moveTo(27, -4)
          ..relativeLineTo(0, 6)
          ..moveTo(24, -1)
          ..relativeLineTo(6, 0);
        return (path, 54, 32);
      case ChatBackground.weave:
        for (final d in [-3.0, 1.0, 5.0]) {
          path
            ..moveTo(-6, d)
            ..relativeLineTo(12, -12)
            ..moveTo(10, d - 12)
            ..relativeLineTo(12, 12);
        }
        return (path, 32, 16);
      case ChatBackground.petals:
        for (final x in [-11.0, 11.0]) {
          for (final y in [-11.0, 11.0]) {
            path
              ..moveTo(0, 0)
              ..quadraticBezierTo(0, y, x, y)
              ..quadraticBezierTo(x, 0, 0, 0);
          }
        }
        path.addOval(Rect.fromCircle(center: const Offset(22, 0), radius: 2));
        return (path, 44, 32);
      case ChatBackground.honeycomb:
        // Each tile owns three edges, shared with the neighboring hexagons.
        path
          ..moveTo(-14, 8)
          ..lineTo(-14, -8)
          ..lineTo(0, -16)
          ..lineTo(14, -8);
        return (path, 28, 24);
      case ChatBackground.rain:
        path
          ..moveTo(-4, 8)
          ..lineTo(4, -8)
          ..moveTo(11, 1)
          ..lineTo(14, -5)
          ..moveTo(18, 10)
          ..lineTo(19, 8);
        return (path, 32, 26);
      case ChatBackground.arches:
        for (final r in [6.0, 11.0, 16.0]) {
          path
            ..moveTo(-r, 0)
            ..cubicTo(-r, -1.33 * r, r, -1.33 * r, r, 0);
        }
        return (path, 32, 16);
      default:
        throw ArgumentError.value(pattern);
    }
  }

  @override
  bool shouldRepaint(_ChatPattern oldDelegate) =>
      oldDelegate.pattern != pattern || oldDelegate.color != color;
}
