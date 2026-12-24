import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/media/audio_player.dart';
import 'package:university_messenger/core/media/media_client.dart';
import 'package:university_messenger/core/media/media_viewer.dart'
    show MediaDownloadButton, formatMediaSize;
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:video_player/video_player.dart';

String audioTrackTitle(AppLocalizations l10n, AudioTrack track) {
  final name = track.originalName?.trim();
  if (name != null && name.isNotEmpty) return name;
  return track.isVoice ? l10n.voiceMessage : l10n.audio;
}

String audioResourceTitle(AppLocalizations l10n, MediaResource resource) {
  final name = resource.originalName?.trim();
  if (name != null && name.isNotEmpty) return name;
  return resource.isVoice ? l10n.voiceMessage : l10n.audio;
}

String _audioKindLabel(AppLocalizations l10n, {required bool voice}) =>
    voice ? l10n.voiceMessage : l10n.audio;

String _formatAudioTime(Duration duration) {
  final seconds = duration.isNegative ? 0 : duration.inSeconds;
  final minutes = seconds ~/ 60;
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}

/// Compact music player pinned inside a chat or above the chat list.
class AudioPlayerBar extends ConsumerWidget {
  const AudioPlayerBar({
    this.padding = const EdgeInsets.fromLTRB(12, 8, 12, 8),
    super.key,
  });

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.watch(audioPlayerProvider);
    final track = controller.track;
    if (track == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final title = audioTrackTitle(l10n, track);
    final kindLabel = _audioKindLabel(l10n, voice: track.isVoice);
    final player = controller.player;
    return Padding(
      padding: padding,
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.surface),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 6, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: AppIcon(
                      track.isVoice
                          ? Icons.mic_rounded
                          : Icons.graphic_eq_rounded,
                      size: AppIconSize.md,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          controller.hasError
                              ? l10n.mediaPlaybackUnavailable
                              : '$kindLabel · ${formatMediaSize(l10n, track.size)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  _AudioPlayButton(
                    loading: controller.isLoading,
                    failed: controller.hasError,
                    player: player,
                    onPressed: controller.isLoading
                        ? null
                        : () => unawaited(controller.toggle()),
                  ),
                  AppIconButton(
                    size: 40,
                    tooltip: l10n.mediaClosePlayer,
                    icon: const AppIcon(
                      Icons.close_rounded,
                      size: AppIconSize.md,
                    ),
                    onPressed: () => unawaited(controller.close()),
                  ),
                ],
              ),
              if (player != null)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(2, 2, 8, 0),
                  child: _AudioProgress(controller: controller, player: player),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline audio attachment that plays in the shared player.
class AudioAttachmentCard extends ConsumerWidget {
  const AudioAttachmentCard({
    required this.resource,
    required this.client,
    this.compact = false,
    super.key,
  });

  final MediaResource resource;
  final MediaClient client;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final controller = ref.watch(audioPlayerProvider);
    final current = controller.isCurrent(resource.id);
    final loading = current && controller.isLoading;
    final failed = current && controller.hasError;
    final player = current ? controller.player : null;
    final title = audioResourceTitle(l10n, resource);
    final kindLabel = _audioKindLabel(l10n, voice: resource.isVoice);
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 4, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _AudioPlayButton(
                loading: loading,
                failed: failed,
                player: player,
                size: 42,
                onPressed: loading
                    ? null
                    : () => unawaited(controller.toggleResource(resource)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      failed
                          ? l10n.mediaPlaybackUnavailable
                          : '$kindLabel · ${formatMediaSize(l10n, resource.size)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: failed
                            ? scheme.error
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (!compact)
                MediaDownloadButton(
                  key: ValueKey(resource.id),
                  client: client,
                  mediaId: resource.id,
                  resource: resource,
                ),
            ],
          ),
          if (player != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(2, 2, 8, 0),
              child: _AudioProgress(controller: controller, player: player),
            ),
        ],
      ),
    );
  }
}

class _AudioPlayButton extends StatelessWidget {
  const _AudioPlayButton({
    required this.loading,
    required this.failed,
    required this.player,
    required this.onPressed,
    this.size = 40,
  });

  final bool loading;
  final bool failed;
  final VideoPlayerController? player;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget button({required bool playing}) => AppIconButton(
      size: size,
      style: const shadcn.ButtonStyle.primary(
        shape: shadcn.ButtonShape.circle,
        density: shadcn.ButtonDensity.icon,
      ),
      tooltip: playing ? l10n.mediaPause : l10n.mediaPlay,
      icon: loading
          ? const SizedBox.square(
              dimension: 18,
              child: shadcn.CircularProgressIndicator(strokeWidth: 2),
            )
          : AppIcon(
              playing
                  ? Icons.pause_rounded
                  : failed
                  ? Icons.refresh_rounded
                  : Icons.play_arrow_rounded,
              size: AppIconSize.md,
            ),
      onPressed: onPressed,
    );
    final activePlayer = player;
    if (activePlayer == null) return button(playing: false);
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: activePlayer,
      builder: (context, value, _) => button(playing: value.isPlaying),
    );
  }
}

class _AudioProgress extends StatelessWidget {
  const _AudioProgress({required this.controller, required this.player});

  final AudioPlayerController controller;
  final VideoPlayerController player;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: player,
      builder: (context, value, _) {
        final totalMs = value.duration.inMilliseconds;
        final canSeek = totalMs > 0;
        final elapsedMs = canSeek
            ? value.position.inMilliseconds.clamp(0, totalMs)
            : 0;
        final fraction = canSeek ? elapsedMs / totalMs : 0.0;
        const step = 0.01;
        Duration timeAt(double progress) =>
            Duration(milliseconds: (progress.clamp(0.0, 1.0) * totalMs).round());
        final elapsed = Duration(milliseconds: elapsedMs);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Directionality(
              textDirection: TextDirection.ltr,
              child: Semantics(
                label: l10n.mediaPlaybackPosition,
                slider: true,
                enabled: canSeek,
                value: _formatAudioTime(elapsed),
                increasedValue: _formatAudioTime(
                  timeAt(fraction + step),
                ),
                decreasedValue: _formatAudioTime(
                  timeAt(fraction - step),
                ),
                onIncrease: canSeek
                    ? () => unawaited(controller.seek(timeAt(fraction + step)))
                    : null,
                onDecrease: canSeek
                    ? () => unawaited(controller.seek(timeAt(fraction - step)))
                    : null,
                child: shadcn.Slider(
                  value: shadcn.SliderValue.single(fraction),
                  increaseStep: step,
                  decreaseStep: step,
                  enabled: canSeek,
                  onChangeEnd: (next) =>
                      unawaited(controller.seek(timeAt(next.value))),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatAudioTime(elapsed),
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  Text(
                    _formatAudioTime(value.duration),
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
