import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/auth_form_widgets.dart';
import 'package:university_messenger/core/widgets/auth_scaffold.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.watch(authControllerProvider);
    final error = localizedAuthError(l10n, controller.state.errorCode);
    return AuthScaffold(
      title: error == null
          ? l10n.authRestoringTitle
          : l10n.authRestoreFailedTitle,
      description: error ?? l10n.authRestoringBody,
      centered: true,
      leading: AuthStageIcon(
        error == null
            ? shadcn.LucideIcons.shieldCheck
            : shadcn.LucideIcons.circleAlert,
        illustrated: true,
        tone: error == null ? AuthTone.brand : AuthTone.warning,
      ),
      child: error == null
          ? Center(
              child: SizedBox(
                width: 160,
                child: LinearProgressIndicator(
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(8),
                  semanticsLabel: l10n.authRestoringTitle,
                ),
              ),
            )
          : AuthPrimaryButton(
              label: l10n.tryAgain,
              icon: Icons.refresh_rounded,
              onPressed: controller.retryBootstrap,
            ),
    );
  }
}
