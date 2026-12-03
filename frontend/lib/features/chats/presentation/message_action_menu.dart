import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:university_messenger/core/widgets/radial_action_button.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class MessageMenuAction<T> {
  const MessageMenuAction(
    this.value,
    this.icon,
    this.label, {
    this.destructive = false,
  });

  final T value;
  final IconData icon;
  final String label;
  final bool destructive;
}

Future<T?> showMessageActionMenu<T>(
  BuildContext context, {
  required Offset position,
  required List<MessageMenuAction<T>> actions,
}) {
  final overlay =
      Navigator.of(
            context,
            rootNavigator: true,
          ).overlay!.context.findRenderObject()!
          as RenderBox;
  final anchor = overlay.globalToLocal(position);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.l10n.dismiss,
    barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: .30),
    requestFocus: true,
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180),
    transitionBuilder: (_, _, _, child) => child,
    pageBuilder: (context, animation, _) => _MessageActionFan(
      anchor: anchor,
      animation: animation,
      actions: actions,
    ),
  );
}

class _MessageActionFan<T> extends StatelessWidget {
  const _MessageActionFan({
    required this.anchor,
    required this.animation,
    required this.actions,
  });

  final Offset anchor;
  final Animation<double> animation;
  final List<MessageMenuAction<T>> actions;

  @override
  Widget build(BuildContext context) {
    const diameter = RadialActionButton.diameter;
    const gap = 8.0;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final padding = MediaQuery.viewPaddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final insets = EdgeInsets.fromLTRB(
      padding.left + gap,
      padding.top + gap,
      padding.right + gap,
      math.max(padding.bottom, keyboard) + gap,
    );
    void dismiss([T? value]) {
      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, value);
      }
    }

    final close = FocusTraversalOrder(
      order: const NumericFocusOrder(0),
      child: RadialActionButton(
        icon: Icons.close,
        label: context.l10n.close,
        autofocus: true,
        onPressed: dismiss,
      ),
    );
    final buttons = [
      for (final (index, action) in actions.indexed)
        FocusTraversalOrder(
          order: NumericFocusOrder(index + 1.0),
          child: RadialActionButton(
            icon: action.icon,
            label: action.label,
            destructive: action.destructive,
            onPressed: () => dismiss(action.value),
          ),
        ),
    ];

    final layout = Padding(
      padding: insets,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bounds = Offset.zero & constraints.biggest;
          final origin = anchor - insets.topLeft;
          final fan = _ActionFan(
            buttons: actions.length,
            diameter: diameter,
            edgeGap: gap,
          );
          final margin = fan.radius + diameter / 2;
          if (bounds.shortestSide < margin * 2) {
            return Center(
              child: SingleChildScrollView(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: gap,
                  runSpacing: gap,
                  children: [close, ...buttons],
                ),
              ),
            );
          }

          final center = Offset(
            origin.dx.clamp(margin, bounds.width - margin),
            origin.dy.clamp(margin, bounds.height - margin),
          );
          return AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final progress = Curves.easeOutCubic.transform(animation.value);
              Widget place(Widget button, Offset destination) {
                final offset = Offset.lerp(origin, destination, progress)!;
                return Positioned(
                  left: offset.dx - diameter / 2,
                  top: offset.dy - diameter / 2,
                  child: FadeTransition(opacity: animation, child: button),
                );
              }

              return Stack(
                fit: StackFit.expand,
                children: [
                  for (final (index, button) in buttons.indexed)
                    place(
                      button,
                      center +
                          Offset.fromDirection(
                            // Mirror the fan in Persian so the actions keep
                            // their reading order.
                            rtl
                                ? math.pi - fan.angleAt(index)
                                : fan.angleAt(index),
                            fan.radius,
                          ),
                    ),
                  place(close, center),
                ],
              );
            },
          );
        },
      ),
    );
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): dismiss},
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: layout,
      ),
    );
  }
}

/// Geometry for an open fan of message actions.
///
/// A full ring reads as a dial, crowds the buttons, and wraps back onto the
/// message being acted on. The arc therefore stops at three quarters of the
/// circle, centred on the message, leaving the bottom quarter open toward the
/// composer where the close button sits.
class _ActionFan {
  factory _ActionFan({
    required int buttons,
    required double diameter,
    required double edgeGap,
  }) {
    final buttonRadius = diameter / 2;
    var radius = diameter + edgeGap;
    var step = 0.0;
    if (buttons > 1) {
      // Solve the two coupled constraints: the visual sweep (button centres
      // plus their own width) stops at 270 degrees, while neighbouring
      // buttons keep [edgeGap] between their edges.
      for (var pass = 0; pass < 8; pass++) {
        final halfAngle = math.asin(math.min(1, buttonRadius / radius));
        step = math.min(
          math.pi / 2,
          (2 * math.pi - math.pi / 2 - 2 * halfAngle) / (buttons - 1),
        );
        final spacing = (diameter + edgeGap) / (2 * math.sin(step / 2));
        if (spacing <= radius) break;
        radius = spacing;
      }
    }
    return _ActionFan._(buttons: buttons, radius: radius, step: step);
  }

  const _ActionFan._({
    required this.buttons,
    required this.radius,
    required this.step,
  });

  final int buttons;
  final double radius;
  final double step;

  /// Angle of the button at [index], measured clockwise from the positive
  /// x-axis. The fan is centred on the top of the circle and opens downward.
  double angleAt(int index) {
    if (buttons <= 1) return -math.pi / 2;
    final start = -math.pi / 2 - step * (buttons - 1) / 2;
    return start + step * index;
  }
}
