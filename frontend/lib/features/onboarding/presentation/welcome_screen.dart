import 'package:flutter/material.dart';
import 'package:university_messenger/core/widgets/auth_scaffold.dart';
import 'package:university_messenger/features/onboarding/presentation/components/center_next_button.dart';
import 'package:university_messenger/features/onboarding/presentation/components/channels_view.dart';
import 'package:university_messenger/features/onboarding/presentation/components/introduction_slide.dart';
import 'package:university_messenger/features/onboarding/presentation/components/messaging_view.dart';
import 'package:university_messenger/features/onboarding/presentation/components/splash_view.dart';
import 'package:university_messenger/features/onboarding/presentation/components/top_back_skip_view.dart';
import 'package:university_messenger/features/onboarding/presentation/components/verification_view.dart';
import 'package:university_messenger/features/onboarding/presentation/components/welcome_view.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    required this.onFinish,
    required this.settingsAction,
    super.key,
  });

  final VoidCallback onFinish;
  final Widget settingsAction;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  static const _stepDuration = Duration(milliseconds: 680);
  static const _skipDuration = Duration(milliseconds: 1200);

  late final _timeline = AnimationController(
    vsync: this,
    upperBound: IntroductionStep.welcome.position,
  )..addStatusListener(_onTimelineStatus);

  IntroductionStep _step = IntroductionStep.splash;
  IntroductionStep? _previousStep;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) && _previousStep != null) {
      _previousStep = null;
      _timeline.value = _step.position;
    }
  }

  @override
  void dispose() {
    _timeline.dispose();
    super.dispose();
  }

  void _onTimelineStatus(AnimationStatus status) {
    if (_previousStep != null &&
        (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed)) {
      setState(() => _previousStep = null);
    }
  }

  void _goTo(IntroductionStep next, {Duration duration = _stepDuration}) {
    if (_previousStep != null || next == _step) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _timeline.value = next.position;
      setState(() => _step = next);
      return;
    }

    final previous = _step;
    setState(() {
      _previousStep = previous;
      _step = next;
    });
    if (next.index > previous.index) {
      _timeline.animateTo(next.position, duration: duration);
    } else {
      _timeline.animateBack(next.position, duration: duration);
    }
  }

  void _back() {
    if (_step != IntroductionStep.splash) {
      _goTo(IntroductionStep.values[_step.index - 1]);
    }
  }

  void _skip() {
    _goTo(
      IntroductionStep.welcome,
      duration: _step == IntroductionStep.channels
          ? _stepDuration
          : _skipDuration,
    );
  }

  void _next() {
    if (_previousStep != null) return;
    if (_step == IntroductionStep.welcome) {
      widget.onFinish();
    } else {
      _goTo(IntroductionStep.values[_step.index + 1]);
    }
  }

  Widget _scenes(bool wide) {
    final moving = _previousStep != null;
    final previous = _previousStep ?? _step;
    final forward = _step.index >= previous.index;
    final first = forward ? previous : _step;
    final last = forward ? _step : previous;
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final step in IntroductionStep.values.getRange(
            first.index,
            last.index + 1,
          ))
            ExcludeFocus(
              key: ValueKey(step),
              excluding: moving,
              child: ExcludeSemantics(
                excluding: moving,
                child: IgnorePointer(
                  ignoring: moving,
                  child: switch (step) {
                    IntroductionStep.splash => SplashView(
                      timeline: _timeline,
                      wide: wide,
                      onBegin: _next,
                    ),
                    IntroductionStep.messaging => MessagingView(
                      timeline: _timeline,
                      wide: wide,
                    ),
                    IntroductionStep.verification => VerificationView(
                      timeline: _timeline,
                      wide: wide,
                    ),
                    IntroductionStep.channels => ChannelsView(
                      timeline: _timeline,
                      wide: wide,
                    ),
                    IntroductionStep.welcome => WelcomeView(
                      timeline: _timeline,
                      wide: wide,
                    ),
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: _step == IntroductionStep.splash && _previousStep == null,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final wide = width >= AuthScaffold.desktopBreakpoint;
        final gutter = width < 360 ? 16.0 : 24.0;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: TopBackSkipView(
                timeline: _timeline,
                onBack: _back,
                onSkip: _skip,
                settingsAction: widget.settingsAction,
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 1040 : 520),
                  child: ClipRect(
                    child: Column(
                      children: [
                        Expanded(child: _scenes(wide)),
                        CenterNextButton(
                          timeline: _timeline,
                          step: _previousStep ?? _step,
                          onNext: _next,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
