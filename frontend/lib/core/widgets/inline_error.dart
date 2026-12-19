import 'package:flutter/widgets.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

class InlineError extends StatelessWidget {
  const InlineError({required this.message, super.key});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      child: message == null
          ? const SizedBox.shrink()
          : Semantics(
              liveRegion: true,
              child: shadcn.Alert.destructive(
                leading: const AppIcon(
                  shadcn.LucideIcons.circleAlert,
                  size: AppIconSize.md,
                ),
                title: Text(message!),
              ),
            ),
    );
  }
}
