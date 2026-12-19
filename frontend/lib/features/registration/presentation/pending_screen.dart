import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/auth_form_widgets.dart';
import 'package:university_messenger/features/auth/presentation/auth_form_scaffold.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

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
    final checking = state.isBusy && !_signingOut;
    return AuthFormScaffold(
      title: l10n.pendingTitle,
      description: l10n.pendingBody,
      maxWidth: AuthFormScaffold.registrationWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PendingStatus(
            submittedLabel: l10n.submitted,
            pendingLabel: l10n.authPendingApproval,
          ),
          const SizedBox(height: 14),
          AuthFootnote(
            icon: shadcn.LucideIcons.clock,
            message: l10n.authAutomaticStatusCheck,
          ),
          if (lastChecked != null) ...[
            const SizedBox(height: 8),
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
            label: checking ? l10n.checking : l10n.refreshStatus,
            isLoading: checking,
            icon: shadcn.LucideIcons.rotateCw,
            onPressed: state.isBusy ? null : _refresh,
          ),
          const SizedBox(height: 8),
          Align(
            child: TextButton(
              onPressed: state.isBusy ? null : _signOut,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  if (_signingOut)
                    const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  Flexible(
                    child: Text(l10n.logout, textAlign: TextAlign.center),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingStatus extends StatelessWidget {
  const _PendingStatus({
    required this.submittedLabel,
    required this.pendingLabel,
  });

  final String submittedLabel;
  final String pendingLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ListTileTheme.merge(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        horizontalTitleGap: 12,
        minLeadingWidth: 20,
        minTileHeight: 48,
        minVerticalPadding: 10,
        titleTextStyle: theme.textTheme.bodyMedium,
        child: Column(
          children: [
            ListTile(
              leading: AppIcon(
                shadcn.LucideIcons.circleCheck,
                size: AppIconSize.md,
                color: authToneColor(context, AuthTone.success),
              ),
              title: Text(submittedLabel),
            ),
            const Divider(height: 1),
            ListTile(
              leading: AppIcon(
                shadcn.LucideIcons.hourglass,
                size: AppIconSize.md,
                color: scheme.primary,
              ),
              title: Text(
                pendingLabel,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
