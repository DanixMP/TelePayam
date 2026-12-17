import 'package:flutter/material.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

/// Connects the three symbols for each scene using the active app palette.
class IntroductionArtwork extends StatelessWidget {
  const IntroductionArtwork({
    required this.subject,
    required this.startIcon,
    required this.endIcon,
    super.key,
  });

  final Widget subject;
  final IconData startIcon;
  final IconData endIcon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: AspectRatio(
          aspectRatio: 1.55,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final badgeSize = width * 0.17;
              final subjectSize = width * 0.34;
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _FlightPath(
                          Directionality.of(context),
                          colors.onPrimaryContainer.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                    Align(
                      alignment: const AlignmentDirectional(-0.75, 0.53),
                      child: _badge(colors, badgeSize, AppIcon(startIcon)),
                    ),
                    Align(
                      alignment: const AlignmentDirectional(0.75, -0.53),
                      child: _badge(colors, badgeSize, AppIcon(endIcon)),
                    ),
                    _badge(colors, subjectSize, subject),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _badge(ColorScheme colors, double size, Widget child) =>
      SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.surfaceContainerLow,
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: EdgeInsets.all(size * 0.10),
            child: IconTheme(
              data: IconThemeData(color: colors.onSurface, size: size * 0.5),
              child: Center(child: child),
            ),
          ),
        ),
      );
}

class _FlightPath extends CustomPainter {
  const _FlightPath(this.direction, this.color);

  final TextDirection direction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    double x(double fraction) =>
        size.width * (direction == TextDirection.rtl ? 1 - fraction : fraction);
    double y(double fraction) => size.height * fraction;

    final path = Path()
      ..moveTo(x(0.19), y(0.68))
      ..cubicTo(x(0.39), y(0.93), x(0.60), y(0.07), x(0.81), y(0.32));
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _FlightPath oldDelegate) =>
      direction != oldDelegate.direction || color != oldDelegate.color;
}
