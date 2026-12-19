import 'dart:math' as math;

import 'package:flutter/material.dart';

enum IntroductionStep {
  splash(0),
  messaging(0.2),
  verification(0.4),
  channels(0.6),
  welcome(0.8);

  const IntroductionStep(this.position);

  final double position;

  // Each scene's entrance occupies the same timeline segment as the previous
  // scene's departure. The controls use these segments too.
  Curve get entrance => Interval(
    values[index - 1].position,
    position,
    curve: Curves.fastOutSlowIn,
  );
}

/// The common layout; each view supplies its own text and artwork motion.
class IntroductionSlide extends StatelessWidget {
  const IntroductionSlide({
    required this.step,
    required this.timeline,
    required this.wide,
    required this.title,
    required this.body,
    required this.artwork,
    this.copyFirst = false,
    this.titleEnter = Offset.zero,
    this.titleExit = Offset.zero,
    this.bodyEnter = Offset.zero,
    this.bodyExit = Offset.zero,
    this.artworkEnter = Offset.zero,
    this.artworkExit = Offset.zero,
    this.action,
    super.key,
  });

  final IntroductionStep step;
  final Animation<double> timeline;
  final bool wide;
  final String title;
  final String body;
  final Widget artwork;
  final bool copyFirst;
  final Offset titleEnter;
  final Offset titleExit;
  final Offset bodyEnter;
  final Offset bodyExit;
  final Offset artworkEnter;
  final Offset artworkExit;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final direction = Directionality.of(context);
    final entrance = step == IntroductionStep.splash
        ? null
        : timeline.drive(CurveTween(curve: step.entrance));
    final exit = step == IntroductionStep.welcome
        ? null
        : timeline.drive(
            CurveTween(curve: IntroductionStep.values[step.index + 1].entrance),
          );

    Widget move(
      Widget child, {
      Offset from = Offset.zero,
      Offset to = Offset.zero,
    }) {
      if (entrance != null && from != Offset.zero) {
        child = SlideTransition(
          position: entrance.drive(Tween(begin: from, end: Offset.zero)),
          textDirection: direction,
          child: child,
        );
      }
      if (exit != null && to != Offset.zero) {
        child = SlideTransition(
          position: exit.drive(Tween(begin: Offset.zero, end: to)),
          textDirection: direction,
          child: child,
        );
      }
      return child;
    }

    final textAlign = wide ? TextAlign.start : TextAlign.center;
    final copy = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: wide
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      spacing: 10,
      children: [
        move(
          Semantics(
            header: true,
            child: Text(
              title,
              style:
                  (wide
                          ? theme.textTheme.displaySmall
                          : theme.textTheme.headlineMedium)
                      ?.copyWith(height: 1.35, letterSpacing: 0),
              textAlign: textAlign,
            ),
          ),
          from: titleEnter,
          to: titleExit,
        ),
        move(
          Text(
            body,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.65,
            ),
            textAlign: textAlign,
          ),
          from: bodyEnter,
          to: bodyExit,
        ),
        if (action != null)
          Padding(padding: const EdgeInsets.only(top: 10), child: action!),
      ],
    );

    return move(
      LayoutBuilder(
        builder: (context, constraints) {
          final illustration = Center(
            child: move(
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: math.max(
                    120.0,
                    constraints.maxHeight * (wide ? 0.7 : 0.44),
                  ),
                ),
                child: artwork,
              ),
              from: artworkEnter,
              to: artworkExit,
            ),
          );
          final parts = copyFirst ? [copy, illustration] : [illustration, copy];
          return SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0.0, constraints.maxHeight - 32),
              ),
              child: Center(
                child: wide
                    ? Row(
                        spacing: 48,
                        children: [
                          for (final part in parts) Expanded(child: part),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 24,
                        children: parts,
                      ),
              ),
            ),
          );
        },
      ),
      from: step == IntroductionStep.messaging
          ? const Offset(0, 1)
          : const Offset(1, 0),
      to: step == IntroductionStep.splash
          ? const Offset(0, -1)
          : const Offset(-1, 0),
    );
  }
}
