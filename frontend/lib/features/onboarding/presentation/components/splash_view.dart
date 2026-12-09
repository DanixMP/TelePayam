import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/core/widgets/messenger_mark.dart';
import 'package:university_messenger/features/onboarding/presentation/components/introduction_artwork.dart';
import 'package:university_messenger/features/onboarding/presentation/components/introduction_slide.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class SplashView extends StatelessWidget {
  const SplashView({
    required this.timeline,
    required this.wide,
    required this.onBegin,
    super.key,
  });

  final Animation<double> timeline;
  final bool wide;
  final VoidCallback onBegin;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return IntroductionSlide(
      step: IntroductionStep.splash,
      timeline: timeline,
      wide: wide,
      title: l10n.welcomeTitle,
      body: l10n.welcomeBody,
      artwork: const IntroductionArtwork(
        subject: MessengerMark(size: 128),
        startIcon: shadcn.LucideIcons.graduationCap,
        endIcon: shadcn.LucideIcons.messageCircle,
      ),
      action: FilledButton(
        onPressed: onBegin,
        style: FilledButton.styleFrom(
          minimumSize: const Size(180, 58),
          shape: const StadiumBorder(),
        ),
        child: Text(l10n.continueLabel, textAlign: TextAlign.center),
      ),
    );
  }
}
