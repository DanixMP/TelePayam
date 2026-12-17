import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:university_messenger/features/onboarding/presentation/components/introduction_slide.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

class CenterNextButton extends StatelessWidget {
  const CenterNextButton({
    required this.timeline,
    required this.step,
    required this.onNext,
    super.key,
  });

  static const _buttonSize = 58.0;
  static const _dotSize = 7.0;
  static const _gap = 12.0;

  final Animation<double> timeline;
  final IntroductionStep step;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final steps = IntroductionStep.values;
    final entrance = IntroductionStep.messaging.entrance;
    final expansion = IntroductionStep.welcome.entrance;

    return LayoutBuilder(
      builder: (context, constraints) => AnimatedBuilder(
        animation: timeline,
        builder: (context, _) {
          final reveal = entrance.transform(timeline.value);
          if (reveal == 0) {
            // Keep the scene viewport steady when the footer rises in.
            return const SizedBox(height: _buttonSize + _dotSize + 2 * _gap);
          }

          final expanded = expansion.transform(timeline.value);
          final dots = Semantics(
            label: l10n.introductionProgress(step.index + 1, steps.length),
            liveRegion: true,
            child: Opacity(
              opacity: 1 - expanded,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: _dotSize,
                children: [
                  for (final page in steps.skip(1)) _dot(page, colors),
                ],
              ),
            ),
          );
          final action = _action(
            context,
            fullWidth: math.min(272.0, constraints.maxWidth),
            expanded: expanded,
          );
          return FractionalTranslation(
            translation: Offset(0, 1 - reveal),
            child: Padding(
              padding: const EdgeInsets.only(top: _gap),
              child: Transform.translate(
                offset: Offset(0, -_gap * (1 - expanded)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: _gap,
                  children: [dots, action],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _action(
    BuildContext context, {
    required double fullWidth,
    required double expanded,
  }) {
    final l10n = context.l10n;
    final collapsed = fullWidth <= _buttonSize ? 1.0 : _buttonSize / fullWidth;
    final widthFactor = lerpDouble(collapsed, 1, expanded)!;
    final radius = lerpDouble(_buttonSize / 2, 14, expanded)!;
    final labelProgress = const Interval(0.56, 1).transform(expanded);
    const arrow = AppIcon(Icons.arrow_forward_rounded);

    final content = Stack(
      alignment: Alignment.center,
      children: [
        if (labelProgress < 1)
          Opacity(
            opacity: 1 - labelProgress,
            child: FractionalTranslation(
              translation: Offset(0, -0.8 * labelProgress),
              child: arrow,
            ),
          ),
        if (labelProgress > 0)
          ExcludeSemantics(
            excluding: labelProgress < 1,
            child: Align(
              heightFactor: labelProgress,
              child: Opacity(
                opacity: labelProgress,
                child: FractionalTranslation(
                  translation: Offset(0, 1 - labelProgress),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      spacing: 10,
                      children: [
                        Flexible(
                          child: Text(l10n.introductionContinueWithPhone),
                        ),
                        arrow,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    return Tooltip(
      message: expanded == 1 ? '' : l10n.introductionNext,
      child: FilledButton(
        onPressed: onNext,
        clipBehavior: Clip.antiAlias,
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, _buttonSize),
          padding: EdgeInsets.zero,
          animationDuration: Duration.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
        child: Align(
          // Lay out the label at its final width while the button opens.
          widthFactor: widthFactor,
          heightFactor: 1,
          child: SizedBox(width: fullWidth, child: content),
        ),
      ),
    );
  }

  Widget _dot(IntroductionStep page, ColorScheme colors) {
    final enter = page.entrance.transform(timeline.value);
    final exit = page == IntroductionStep.welcome
        ? 0.0
        : IntroductionStep.values[page.index + 1].entrance.transform(
            timeline.value,
          );
    final emphasis = enter * (1 - exit);
    return Container(
      width: lerpDouble(_dotSize, 20, emphasis),
      height: _dotSize,
      decoration: BoxDecoration(
        color: Color.lerp(colors.outline, colors.primary, emphasis),
        borderRadius: BorderRadius.circular(_dotSize / 2),
      ),
    );
  }
}
