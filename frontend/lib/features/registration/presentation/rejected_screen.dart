import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/auth_form_widgets.dart';
import 'package:university_messenger/core/widgets/auth_scaffold.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class RejectedScreen extends ConsumerWidget {
  const RejectedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.watch(authControllerProvider);
    final state = controller.state;
    final profilePath = switch (state.account?.role) {
      UserRole.student => '/register/student',
      UserRole.professor => '/register/professor',
      _ => null,
    };
    final note = state.account?.correctionNote?.trim();
    return AuthScaffold(
      title: l10n.rejectedTitle,
      description: l10n.rejectedBody,
      currentStep: 3,
      centered: true,
      leading: const AuthStageIcon(
        shadcn.LucideIcons.filePenLine,
        illustrated: true,
        tone: AuthTone.warning,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (note != null && note.isNotEmpty) ...[
            AuthNotice(
              icon: shadcn.LucideIcons.messageSquare,
              title: l10n.authCorrectionNote,
              message: note,
              tone: AuthTone.warning,
            ),
            const SizedBox(height: 16),
          ],
          if (state.errorCode != null) ...[
            AuthError(message: localizedAuthError(l10n, state.errorCode)),
            const SizedBox(height: 16),
          ],
          if (profilePath != null) ...[
            AuthPrimaryButton(
              label: l10n.correctSubmission,
              icon: shadcn.LucideIcons.pencil,
              onPressed: state.isBusy ? null : () => context.go(profilePath),
            ),
            const SizedBox(height: 10),
          ],
          AuthSecondaryButton(
            label: l10n.logout,
            icon: Icons.logout_rounded,
            isLoading: state.isBusy,
            onPressed: state.isBusy ? null : controller.logout,
          ),
        ],
      ),
    );
  }
}
