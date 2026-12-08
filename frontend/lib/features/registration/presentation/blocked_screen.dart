import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/auth_form_widgets.dart';
import 'package:university_messenger/core/widgets/auth_scaffold.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class BlockedScreen extends ConsumerWidget {
  const BlockedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.watch(authControllerProvider);
    final status = controller.state.account?.status;
    final blocked =
        status == AccountStatus.suspended || status == AccountStatus.banned;
    return AuthScaffold(
      title: blocked ? l10n.blockedTitle : l10n.authUnavailableTitle,
      description: blocked ? l10n.blockedBody : l10n.authUnavailableBody,
      currentStep: 3,
      centered: true,
      leading: AuthStageIcon(
        shadcn.LucideIcons.lockKeyhole,
        illustrated: true,
        tone: blocked ? AuthTone.danger : AuthTone.warning,
      ),
      child: AuthSecondaryButton(
        label: l10n.logout,
        icon: Icons.logout_rounded,
        isLoading: controller.state.isBusy,
        onPressed: controller.state.isBusy ? null : controller.logout,
      ),
    );
  }
}
