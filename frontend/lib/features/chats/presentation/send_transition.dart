import 'package:flutter/material.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/chat_backdrop.dart';

/// The chat overlay and experiment preview both use coordinates in their
/// enclosing Stack. Keep the actual message at its final layout size throughout.
class SendTransition extends StatelessWidget {
  const SendTransition({
    required this.style,
    required this.animation,
    required this.target,
    required this.button,
    required this.field,
    required this.fieldColor,
    required this.rightEdge,
    required this.child,
    super.key,
  });

  final SendAnimationStyle style;
  final Animation<double> animation;
  final Rect target;
  final Rect button;
  final Rect field;
  final Color fieldColor;
  final double rightEdge;
  final Widget child;

  static Duration duration(SendAnimationStyle style, double speed) {
    final ms = switch (style) {
      SendAnimationStyle.off => 0,
      SendAnimationStyle.fromButton => 205,
      SendAnimationStyle.fromBar => 225,
      SendAnimationStyle.fromSide => 165,
      SendAnimationStyle.pop => 190,
    };
    return Duration(milliseconds: (ms / speed).round());
  }

  @override
  Widget build(BuildContext context) {
    final bubbleColor = ChatBackdrop.bubbleColor(context, mine: true);
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = animation.value;
        Widget atTarget(Widget bubble) =>
            Positioned.fromRect(rect: target, child: bubble);
        switch (style) {
          case SendAnimationStyle.off:
            return atTarget(child!);
          case SendAnimationStyle.fromButton:
            // Rise ahead of the horizontal travel, then unfold to full size.
            final x = Curves.easeOutQuad.transform(t);
            final y = Curves.easeOutQuart.transform(t);
            final delta = button.center - target.center;
            final startScale = (button.shortestSide / target.longestSide).clamp(
              .08,
              .60,
            );
            final scale =
                startScale +
                (1 - startScale) * Curves.easeOutCubic.transform(t);
            return atTarget(
              Transform.translate(
                offset: Offset(delta.dx * (1 - x), delta.dy * (1 - y)),
                child: Transform.scale(scale: scale, child: child),
              ),
            );
          case SendAnimationStyle.fromBar:
            final travel = Curves.easeOutCubic.transform(t);
            final rect = Rect.lerp(field, target, travel)!;
            final color = Color.lerp(
              fieldColor,
              bubbleColor,
              const Interval(0, .7, curve: Curves.easeOut).transform(t),
            );
            final radius = BorderRadius.lerp(
              BorderRadius.circular(field.height / 2),
              const BorderRadius.all(Radius.circular(AppRadius.bubble))
                  .copyWith(
                    bottomRight: const Radius.circular(AppRadius.bubbleTail),
                  ),
              travel,
            );
            return Positioned.fromRect(
              rect: rect,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(color: color, borderRadius: radius),
                child: OverflowBox(
                  alignment: Alignment.bottomRight,
                  minWidth: target.width,
                  maxWidth: target.width,
                  minHeight: target.height,
                  maxHeight: target.height,
                  child: Opacity(
                    opacity: const Interval(
                      .1,
                      .68,
                      curve: Curves.easeOut,
                    ).transform(t),
                    child: child,
                  ),
                ),
              ),
            );
          case SendAnimationStyle.fromSide:
            // The outgoing column is right-aligned in both locales.
            final slide = const Cubic(.12, .78, .24, 1).transform(t);
            return atTarget(
              Transform.translate(
                offset: Offset((rightEdge - target.left) * (1 - slide), 0),
                child: child,
              ),
            );
          case SendAnimationStyle.pop:
            // Pin the tail in place and let the opposite corner spring back.
            final scale = t < .6
                ? .65 + .39 * Curves.easeOutCubic.transform(t / .6)
                : 1.04 - .04 * Curves.easeInOut.transform((t - .6) / .4);
            return atTarget(
              Transform.scale(
                alignment: Alignment.bottomRight,
                scale: scale,
                child: child,
              ),
            );
        }
      },
    );
  }
}
