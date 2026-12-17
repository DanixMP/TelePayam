import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/features/onboarding/presentation/components/introduction_artwork.dart';
import 'package:university_messenger/features/onboarding/presentation/components/introduction_slide.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

class MessagingView extends StatelessWidget {
  const MessagingView({required this.timeline, required this.wide, super.key});

  final Animation<double> timeline;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return IntroductionSlide(
      step: IntroductionStep.messaging,
      timeline: timeline,
      wide: wide,
      title: l10n.introductionMessagingTitle,
      body: l10n.introductionMessagingBody,
      copyFirst: true,
      titleEnter: const Offset(0, -2),
      bodyExit: const Offset(-2, 0),
      artworkExit: const Offset(-4, 0),
      artwork: const IntroductionArtwork(
        subject: AppIcon(shadcn.LucideIcons.messagesSquare),
        startIcon: shadcn.LucideIcons.usersRound,
        endIcon: shadcn.LucideIcons.checkCheck,
      ),
    );
  }
}
