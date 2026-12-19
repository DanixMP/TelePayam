import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/calls/data/call_media_adapter.dart';
import 'package:university_messenger/features/calls/domain/call_models.dart';
import 'package:university_messenger/features/calls/presentation/call_controller.dart';
import 'package:university_messenger/features/calls/presentation/call_strings.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

void closeCallScreen(BuildContext context, VoidCallback? onClosed) {
  if (onClosed != null) {
    onClosed();
  } else if (Navigator.canPop(context)) {
    Navigator.pop(context);
  } else {
    GoRouter.maybeOf(context)?.go('/home');
  }
}

class CallErrorBanner extends StatelessWidget {
  const CallErrorBanner({
    required this.failure,
    required this.onDismiss,
    this.onRetry,
    super.key,
  });

  final CallFailure failure;
  final VoidCallback onDismiss;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Semantics(
        liveRegion: true,
        child: shadcn.Alert.destructive(
          leading: const AppIcon(
            shadcn.LucideIcons.circleAlert,
            size: AppIconSize.md,
          ),
          title: Text(callErrorLabel(l10n, failure.code)),
          content: Wrap(
            spacing: 8,
            children: [
              if (onRetry != null)
                shadcn.GhostButton(onPressed: onRetry, child: Text(l10n.retry)),
              shadcn.GhostButton(
                onPressed: onDismiss,
                child: Text(l10n.dismiss),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CallIdentity extends StatelessWidget {
  const CallIdentity({
    required this.name,
    required this.status,
    this.video = false,
    this.large = false,
    super.key,
  });

  final String? name;
  final String status;
  final bool video;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final displayName = name?.trim().isNotEmpty == true
        ? name!
        : l10n.callUnknownCaller;
    final avatarSize = large ? 124.0 : 88.0;
    return Semantics(
      label: l10n.callIdentity(displayName, status),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: avatarSize,
            height: avatarSize,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: AppIcon(
              video ? Icons.videocam_rounded : Icons.person_rounded,
              size: large ? AppIconSize.display : AppIconSize.xxl,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            displayName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            status,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class ActiveCallBody extends StatelessWidget {
  const ActiveCallBody({
    required this.controller,
    required this.peerName,
    required this.onClose,
    super.key,
  });

  final CallController controller;
  final String? peerName;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = controller.state;
    final call = state.currentCall;
    if (call == null) {
      return _FinishedCall(title: l10n.callCallUnavailable, onClose: onClose);
    }
    if (call.status == CallStatus.declined || call.status == CallStatus.ended) {
      return _FinishedCall(
        title: call.status == CallStatus.declined
            ? l10n.callDeclined
            : l10n.callCallEnded,
        onClose: onClose,
      );
    }

    final media = controller.media;
    final video =
        !controller.hasLeftCurrentCall &&
        (call.kind == CallKind.video ||
            media.cameraEnabled ||
            media.hasRemoteVideo);
    final active = call.status == CallStatus.active;
    final ending = state.operation == CallOperation.ending;
    final status = ending
        ? l10n.callEnding
        : controller.hasLeftCurrentCall
        ? l10n.callLeft
        : active
        ? _connectionLabel(context, media.connection, state.elapsed)
        : l10n.callRinging;
    final name = peerName?.trim().isNotEmpty == true
        ? peerName!
        : l10n.callUnknownCaller;

    return ColoredBox(
      color: video
          ? Theme.of(context).colorScheme.surfaceContainerHighest
          : Theme.of(context).colorScheme.surfaceContainerLow,
      child: SafeArea(
        child: Column(
          children: [
            _CallTopBar(title: name, status: status, onClose: onClose),
            if (state.failure != null)
              CallErrorBanner(
                failure: state.failure!,
                onDismiss: controller.clearFailure,
                onRetry:
                    active &&
                        !controller.hasLeftCurrentCall &&
                        (media.connection == CallMediaConnection.disconnected ||
                            media.connection == CallMediaConnection.failed)
                    ? controller.retryMediaConnection
                    : null,
              ),
            Expanded(
              child: video
                  ? _VideoStage(controller: controller, peerName: name)
                  : Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        child: CallIdentity(
                          name: name,
                          status: !active && !controller.hasLeftCurrentCall
                              ? l10n.callWaitingForAnswer
                              : status,
                          large: true,
                        ),
                      ),
                    ),
            ),
            _CallControls(
              controller: controller,
              onEnd: () async {
                if (controller.state.currentCall?.id != call.id) return;
                final ended = await controller.endCurrent();
                if (ended &&
                    context.mounted &&
                    controller.state.currentCall?.id == call.id &&
                    ModalRoute.isCurrentOf(context) != false) {
                  onClose();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CallTopBar extends StatelessWidget {
  const _CallTopBar({
    required this.title,
    required this.status,
    required this.onClose,
  });

  final String title;
  final String status;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: CenteredToolbar(
        leading: [
          ToolbarAction(
            child: AppIconButton(
              onPressed: onClose,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const BackButtonIcon(),
            ),
          ),
        ],
        title: ToolbarTitle(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                status,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideoStage extends StatelessWidget {
  const _VideoStage({required this.controller, required this.peerName});

  final CallController controller;
  final String peerName;

  @override
  Widget build(BuildContext context) {
    final media = controller.media;
    return LayoutBuilder(
      builder: (context, constraints) {
        final localWidth = constraints.maxWidth < 600 ? 112.0 : 176.0;
        return Stack(
          fit: StackFit.expand,
          children: [
            media.buildVideoView(
              local: false,
              placeholder: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: CallIdentity(
                    name: peerName,
                    status: context.l10n.callWaitingForVideo,
                    large: constraints.maxHeight > 480,
                    video: true,
                  ),
                ),
              ),
            ),
            if (media.cameraEnabled)
              PositionedDirectional(
                top: 16,
                end: 16,
                width: localWidth,
                height: localWidth * 1.35,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadius.surface),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    child: media.buildVideoView(
                      local: true,
                      placeholder: const Center(
                        child: AppIcon(
                          Icons.videocam_off_rounded,
                          size: AppIconSize.xxl,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CallControls extends StatelessWidget {
  const _CallControls({required this.controller, required this.onEnd});

  final CallController controller;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final media = controller.media;
    final l10n = context.l10n;
    final enabled = controller.canControlMedia;
    final ending = controller.state.operation == CallOperation.ending;
    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!controller.hasLeftCurrentCall) ...[
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                _CallControlButton(
                  icon: media.microphoneEnabled
                      ? Icons.mic_rounded
                      : Icons.mic_off_rounded,
                  label: media.microphoneEnabled
                      ? l10n.callMute
                      : l10n.callUnmute,
                  tooltip: media.microphoneEnabled
                      ? l10n.callMicrophoneOn
                      : l10n.callMicrophoneOff,
                  selected: !media.microphoneEnabled,
                  onPressed: enabled
                      ? () => controller.setMicrophoneEnabled(
                          !media.microphoneEnabled,
                        )
                      : null,
                ),
                _CallControlButton(
                  icon: media.speakerEnabled
                      ? Icons.volume_up_rounded
                      : Icons.volume_down_rounded,
                  label: l10n.callSpeaker,
                  tooltip: !media.canSwitchSpeaker
                      ? l10n.callSpeakerUnavailable
                      : media.speakerEnabled
                      ? l10n.callSpeakerOn
                      : l10n.callSpeakerOff,
                  selected: media.speakerEnabled,
                  onPressed: enabled && media.canSwitchSpeaker
                      ? () =>
                            controller.setSpeakerEnabled(!media.speakerEnabled)
                      : null,
                ),
                _CallControlButton(
                  icon: media.cameraEnabled
                      ? Icons.videocam_rounded
                      : Icons.videocam_off_rounded,
                  label: l10n.callVideo,
                  tooltip: media.cameraEnabled
                      ? l10n.callCameraOn
                      : l10n.callCameraOff,
                  selected: media.cameraEnabled,
                  onPressed: enabled
                      ? () => controller.setCameraEnabled(!media.cameraEnabled)
                      : null,
                ),
                if (media.cameraEnabled)
                  _CallControlButton(
                    icon: Icons.cameraswitch_rounded,
                    label: l10n.callFlipCamera,
                    tooltip: l10n.callSwitchCamera,
                    onPressed: enabled ? controller.switchCamera : null,
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 160),
            child: shadcn.DestructiveButton(
              leading: const AppIcon(
                Icons.call_end_rounded,
                size: AppIconSize.md,
              ),
              onPressed: ending ? null : onEnd,
              child: Text(ending ? l10n.callEnding : l10n.callEndCall),
            ),
          ),
        ],
      ),
    );
  }
}

class _CallControlButton extends StatelessWidget {
  const _CallControlButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onPressed,
    this.selected,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style =
        const shadcn.ButtonStyle.secondary(
              shape: shadcn.ButtonShape.circle,
              density: shadcn.ButtonDensity.icon,
            )
            .withBackgroundColor(
              color: selected == true
                  ? scheme.primaryContainer
                  : scheme.surfaceContainerHighest,
            )
            .withForegroundColor(
              color: selected == true
                  ? scheme.onPrimaryContainer
                  : scheme.onSurfaceVariant,
            );
    return SizedBox(
      width: 64,
      child: Column(
        children: [
          Semantics(
            toggled: selected,
            child: AppIconButton(
              tooltip: tooltip,
              onPressed: onPressed,
              style: style,
              size: 56,
              icon: AppIcon(icon),
            ),
          ),
          const SizedBox(height: 4),
          ExcludeSemantics(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _FinishedCall extends StatelessWidget {
  const _FinishedCall({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  Icons.call_end_rounded,
                  size: AppIconSize.display,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                shadcn.PrimaryButton(
                  onPressed: onClose,
                  child: Text(context.l10n.close),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _connectionLabel(
  BuildContext context,
  CallMediaConnection connection,
  Duration elapsed,
) => switch (connection) {
  CallMediaConnection.connecting ||
  CallMediaConnection.disconnected => context.l10n.callConnecting,
  CallMediaConnection.reconnecting => context.l10n.callReconnecting,
  CallMediaConnection.connected => formatCallDuration(context, elapsed),
  CallMediaConnection.failed => context.l10n.callMediaConnectionError,
};

String formatCallDuration(BuildContext context, Duration duration) {
  final locale = context.l10n.localeName;
  final padded = NumberFormat('00', locale);
  final whole = NumberFormat('0', locale);
  final hours = duration.inHours;
  final minutes = padded.format(duration.inMinutes.remainder(60));
  final seconds = padded.format(duration.inSeconds.remainder(60));
  return hours > 0
      ? '${whole.format(hours)}:$minutes:$seconds'
      : '${whole.format(duration.inMinutes)}:$seconds';
}
