import 'package:flutter/material.dart';
import 'package:university_messenger/core/widgets/messenger_mark.dart';
import 'package:university_messenger/features/onboarding/presentation/components/introduction_slide.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class TopBackSkipView extends StatelessWidget {
  const TopBackSkipView({
    required this.timeline,
    required this.onBack,
    required this.onSkip,
    required this.settingsAction,
    super.key,
  });

  final Animation<double> timeline;
  final VoidCallback onBack;
  final VoidCallback onSkip;
  final Widget settingsAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final direction = Directionality.of(context);
    final entrance = IntroductionStep.messaging.entrance;
    final skipExit = IntroductionStep.welcome.entrance;
    final back = IconButton(
      tooltip: l10n.back,
      style: IconButton.styleFrom(minimumSize: const Size.square(48)),
      onPressed: onBack,
      icon: const BackButtonIcon(),
    );
    final skip = TextButton(
      onPressed: onSkip,
      style: TextButton.styleFrom(minimumSize: const Size.square(48)),
      child: Text(l10n.introductionSkip, textAlign: TextAlign.center),
    );
    final title = Text(
      l10n.appTitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w700),
    );

    return LayoutBuilder(
      builder: (context, constraints) => AnimatedBuilder(
        animation: timeline,
        builder: (context, _) {
          final reveal = entrance.transform(timeline.value);
          final exit = skipExit.transform(timeline.value);
          final skipWidth = reveal * (1 - exit);
          final offsetY = reveal - 1;
          return Row(
            spacing: 8,
            children: [
              SizedBox.square(
                dimension: 48,
                child: ClipRect(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (reveal < 1)
                        Opacity(
                          opacity: 1 - reveal,
                          child: const Center(
                            child: ExcludeSemantics(
                              child: MessengerMark(size: 36),
                            ),
                          ),
                        ),
                      if (reveal > 0)
                        FractionalTranslation(
                          translation: Offset(0, offsetY),
                          child: back,
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(child: title),
              if (skipWidth == 0)
                const SizedBox.shrink()
              else
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.4,
                  ),
                  child: ClipRect(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      widthFactor: skipWidth,
                      heightFactor: 1,
                      child: FractionalTranslation(
                        translation: Offset(
                          (direction == TextDirection.rtl ? -2 : 2) * exit,
                          offsetY,
                        ),
                        child: skip,
                      ),
                    ),
                  ),
                ),
              settingsAction,
            ],
          );
        },
      ),
    );
  }
}
