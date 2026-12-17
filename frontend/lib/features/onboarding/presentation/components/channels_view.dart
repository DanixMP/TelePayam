import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/features/onboarding/presentation/components/introduction_artwork.dart';
import 'package:university_messenger/features/onboarding/presentation/components/introduction_slide.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

class ChannelsView extends StatelessWidget {
  const ChannelsView({required this.timeline, required this.wide, super.key});

  final Animation<double> timeline;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return IntroductionSlide(
      step: IntroductionStep.channels,
      timeline: timeline,
      wide: wide,
      title: l10n.introductionChannelsTitle,
      body: l10n.introductionChannelsBody,
      copyFirst: true,
      bodyEnter: const Offset(2, 0),
      bodyExit: const Offset(-2, 0),
      artworkEnter: const Offset(4, 0),
      artworkExit: const Offset(-4, 0),
      artwork: const IntroductionArtwork(
        subject: AppIcon(shadcn.LucideIcons.megaphone),
        startIcon: shadcn.LucideIcons.bookOpen,
        endIcon: shadcn.LucideIcons.bell,
      ),
    );
  }
}
