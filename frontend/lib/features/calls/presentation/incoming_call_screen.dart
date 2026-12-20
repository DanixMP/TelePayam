import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/calls/domain/call_models.dart';
import 'package:university_messenger/features/calls/presentation/call_controller.dart';
import 'package:university_messenger/features/calls/presentation/call_providers.dart';
import 'package:university_messenger/features/calls/presentation/call_widgets.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

class IncomingCallScreen extends ConsumerWidget {
  const IncomingCallScreen({
    this.callId,
    this.peerName,
    this.onClosed,
    super.key,
  });

  final String? callId;
  final String? peerName;
  final VoidCallback? onClosed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.watch(callControllerProvider);
    final state = controller.state;
    final accountId = ref.read(authControllerProvider).state.account?.id;
    final call = _resolveCall(state, accountId);
    if (call != null && state.currentCall?.id == call.id) {
      return Scaffold(
        body: ActiveCallBody(
          controller: controller,
          peerName: peerName,
          onClose: () => _close(context, controller),
        ),
      );
    }

    final video = call?.kind == CallKind.video;
    final noLongerRinging = call != null && call.status != CallStatus.ringing;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      appBar: IslandAppBar(
        title: Text(l10n.callIncoming),
        leading: AppBackButton(onPressed: () => _close(context, controller)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (state.failure != null)
              CallErrorBanner(
                failure: state.failure!,
                onDismiss: controller.clearFailure,
              ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                    child: CallIdentity(
                      name: peerName,
                      status: noLongerRinging
                          ? l10n.callIncomingCallEnded
                          : video
                          ? l10n.callIncomingVideoCall
                          : l10n.callIncomingAudioCall,
                      video: video,
                      large: true,
                    ),
                  ),
                ),
              ),
            ),
            if (!noLongerRinging && call != null)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _IncomingAction(
                        icon: Icons.call_end_rounded,
                        label: l10n.callDecline,
                        destructive: true,
                        enabled: !state.isBusy,
                        onPressed: () => controller.declineIncoming(call.id),
                      ),
                      _IncomingAction(
                        icon: video
                            ? Icons.videocam_rounded
                            : Icons.call_rounded,
                        label: l10n.callAnswer,
                        enabled: !state.isBusy,
                        onPressed: () => controller.acceptIncoming(call.id),
                      ),
                    ],
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(24),
                child: shadcn.PrimaryButton(
                  onPressed: () => _close(context, controller),
                  child: Text(l10n.close),
                ),
              ),
          ],
        ),
      ),
    );
  }

  CallSession? _resolveCall(CallControllerState state, String? accountId) {
    final incoming = state.incomingCall;
    if (callId == null) {
      final current = state.currentCall;
      if (current != null &&
          current.isIncomingFor(accountId) &&
          (current.isOngoing || incoming == null)) {
        return current;
      }
      return incoming;
    }
    if (incoming?.id == callId) return incoming;
    for (final call in state.history) {
      if (call.id == callId) return call;
    }
    return null;
  }

  void _close(BuildContext context, CallController controller) {
    controller.dismissFinishedCall();
    closeCallScreen(context, onClosed);
  }
}

class _IncomingAction extends StatelessWidget {
  const _IncomingAction({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onPressed,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIconButton(
          tooltip: label,
          onPressed: enabled ? onPressed : null,
          size: 64,
          style: destructive
              ? const shadcn.ButtonStyle.destructive(
                  shape: shadcn.ButtonShape.circle,
                  density: shadcn.ButtonDensity.icon,
                )
              : const shadcn.ButtonStyle.primary(
                  shape: shadcn.ButtonShape.circle,
                  density: shadcn.ButtonDensity.icon,
                ),
          icon: AppIcon(icon, size: AppIconSize.xl),
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: Text(label, style: Theme.of(context).textTheme.labelLarge),
        ),
      ],
    );
  }
}
