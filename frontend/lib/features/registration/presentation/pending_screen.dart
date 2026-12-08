import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/auth_form_widgets.dart';
import 'package:university_messenger/core/widgets/auth_scaffold.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class PendingScreen extends ConsumerStatefulWidget {
  const PendingScreen({super.key});

  @override
  ConsumerState<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends ConsumerState<PendingScreen> {
  Timer? _pollTimer;
  var _signingOut = false;

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) => _refresh());
  }

  Future<void> _refresh() async {
    final controller = ref.read(authControllerProvider);
    if (!controller.state.isBusy) await controller.refreshStatus();
  }

  Future<void> _signOut() async {
    final controller = ref.read(authControllerProvider);
    if (controller.state.isBusy) return;
    setState(() => _signingOut = true);
    await controller.logout();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = ref.watch(authControllerProvider).state;
    final lastChecked = state.lastChecked;
    return AuthScaffold(
      title: l10n.pendingTitle,
      description: l10n.pendingBody,
      currentStep: 3,
      centered: true,
      leading: const AuthStageIcon(
        shadcn.LucideIcons.fileCheck,
        illustrated: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StatusTimeline(
            doneLabel: l10n.submitted,
            activeLabel: l10n.authPendingApproval,
            hint: l10n.authAutomaticStatusCheck,
          ),
          if (lastChecked != null) ...[
            const SizedBox(height: 12),
            Text(
              l10n.lastChecked(
                MaterialLocalizations.of(context).formatTimeOfDay(
                  TimeOfDay.fromDateTime(lastChecked),
                  alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(
                    context,
                  ),
                ),
              ),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (state.errorCode != null) ...[
            const SizedBox(height: 16),
            AuthError(message: localizedAuthError(l10n, state.errorCode)),
          ],
          const SizedBox(height: 24),
          AuthPrimaryButton(
            label: state.isBusy && !_signingOut
                ? l10n.checking
                : l10n.refreshStatus,
            isLoading: state.isBusy && !_signingOut,
            icon: shadcn.LucideIcons.rotateCw,
            onPressed: state.isBusy ? null : _refresh,
          ),
          const SizedBox(height: 10),
          AuthSecondaryButton(
            label: l10n.logout,
            icon: Icons.logout_rounded,
            isLoading: _signingOut,
            onPressed: state.isBusy ? null : _signOut,
          ),
        ],
      ),
    );
  }
}

/// Two-step status card: submitted (done) then awaiting review (current).
class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({
    required this.doneLabel,
    required this.activeLabel,
    required this.hint,
  });

  final String doneLabel;
  final String activeLabel;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final success = authToneColor(context, AuthTone.success);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Row(
              spacing: 12,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: success.withValues(alpha: 0.16),
                    border: Border.all(color: success),
                  ),
                  child: Icon(Icons.check_rounded, size: 16, color: success),
                ),
                Expanded(
                  child: Text(
                    doneLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Row(
              spacing: 12,
              children: [
                SizedBox.square(
                  dimension: 28,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: scheme.primary,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    activeLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: 1, color: scheme.outlineVariant),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    shadcn.LucideIcons.clock,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Expanded(
                  child: Text(
                    hint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
