import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:university_messenger/app/theme/app_tokens.dart';
import 'package:university_messenger/app/theme/auth_theme.dart';
import 'package:university_messenger/core/widgets/auth_steps.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

/// Registration progress.
///
/// [compact] renders a segmented bar on the form surface (small screens);
/// otherwise a vertical timeline on the dark brand panel.
class VerificationThread extends StatelessWidget {
  const VerificationThread({
    required this.currentStep,
    this.compact = false,
    super.key,
  });

  final int currentStep;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final steps = authSteps(l10n);
    final progress = l10n.verificationProgress(
      steps[currentStep],
      currentStep + 1,
      steps.length,
    );
    final numbers = NumberFormat.decimalPattern(l10n.localeName);
    return Semantics(
      label: progress,
      child: ExcludeSemantics(
        child: compact
            ? _SegmentedProgress(
                currentStep: currentStep,
                total: steps.length,
                label: progress,
              )
            : _Timeline(
                currentStep: currentStep,
                steps: steps,
                numbers: numbers,
              ),
      ),
    );
  }
}

class _SegmentedProgress extends StatelessWidget {
  const _SegmentedProgress({
    required this.currentStep,
    required this.total,
    required this.label,
  });

  final int currentStep;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 320);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
          spacing: 6,
          children: [
            for (var i = 0; i < total; i++)
              Expanded(
                child: AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  height: 5,
                  decoration: BoxDecoration(
                    color: i == currentStep
                        ? scheme.primary
                        : i < currentStep
                        ? scheme.primary.withValues(alpha: 0.5)
                        : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({
    required this.currentStep,
    required this.steps,
    required this.numbers,
  });

  final int currentStep;
  final List<String> steps;
  final NumberFormat numbers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final success =
        theme.extension<AppTokens>()?.success ?? const Color(0xFF5BD6A0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < steps.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              Column(
                children: [
                  _Marker(
                    number: numbers.format(i + 1),
                    complete: i < currentStep,
                    active: i == currentStep,
                    success: success,
                  ),
                  if (i != steps.length - 1)
                    Container(
                      width: 2,
                      height: 22,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: i < currentStep
                            ? success.withValues(alpha: 0.6)
                            : Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: SizedBox(
                  height: 32,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      steps[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: i == currentStep
                            ? Colors.white
                            : i < currentStep
                            ? AuthTheme.brandText
                            : AuthTheme.brandMuted,
                        fontWeight: i == currentStep
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _Marker extends StatelessWidget {
  const _Marker({
    required this.number,
    required this.complete,
    required this.active,
    required this.success,
  });

  final String number;
  final bool complete;
  final bool active;
  final Color success;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 260);
    return AnimatedContainer(
      duration: duration,
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active
            ? Colors.white
            : complete
            ? success.withValues(alpha: 0.16)
            : Colors.transparent,
        border: Border.all(
          color: active
              ? Colors.white
              : complete
              ? success
              : Colors.white.withValues(alpha: 0.28),
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: AuthTheme.accent.withValues(alpha: 0.45),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: complete
          ? AppIcon(Icons.check_rounded, size: AppIconSize.sm, color: success)
          : Text(
              number,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: active ? AuthTheme.navy : AuthTheme.brandMuted,
              ),
            ),
    );
  }
}
