import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/media/audio_player.dart';
import 'package:university_messenger/core/media/media_client.dart';
import 'package:university_messenger/core/media/media_viewer.dart'
    show formatMediaSize;
import 'package:university_messenger/core/media/voice_message.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:video_player/video_player.dart';

String audioTrackTitle(AppLocalizations l10n, AudioTrack track) {
  if (track.isVoice) return l10n.voiceMessage;
  final name = track.originalName?.trim();
  if (name != null && name.isNotEmpty) return name;
  return track.isVoice ? l10n.voiceMessage : l10n.audio;
}

String audioResourceTitle(AppLocalizations l10n, MediaResource resource) {
  if (resource.isVoice) return l10n.voiceMessage;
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
    this.padding = const EdgeInsets.fromLTRB(8, 6, 8, 6),
    super.key,
  });

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.watch(audioPlayerProvider);
    final track = controller.track;
    if (track == null) return const SizedBox.shrink();
    if (!track.isVoice) unawaited(controller.loadCover(track.mediaId));
    final scheme = Theme.of(context).colorScheme;
    final title = audioTrackTitle(l10n, track);
    final kindLabel = _audioKindLabel(l10n, voice: track.isVoice);
    final player = controller.player;
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Material(
        color: scheme.surfaceContainerHigh,
        elevation: 2,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useRootNavigator: true,
            useSafeArea: true,
            showDragHandle: true,
            builder: (_) => const _AudioPlayerSheet(),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (player == null)
                    const SizedBox(
                      width: 48,
                      height: 44,
                      child: Icon(Icons.more_horiz_rounded),
                    )
                  else
                    ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: player,
                      builder: (context, value, _) => IconButton(
                        color: scheme.primary,
                        iconSize: 28,
                        icon: Icon(
                          value.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        onPressed: () => unawaited(controller.toggle()),
                      ),
                    ),
                  if (controller.covers[track.mediaId] case final cover?) ...[
                    _Cover(
                      bytes: cover,
                      size: 36,
                      fallback: Icons.music_note_rounded,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          controller.hasError
                              ? l10n.mediaPlaybackUnavailable
                              : kindLabel,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => unawaited(controller.cycleSpeed()),
                    child: Text(
                      '${controller.speed.toString().replaceAll('.0', '')}X',
                    ),
                  ),
                  AppIconButton(
                    size: 36,
                    tooltip: l10n.mediaClosePlayer,
                    icon: const AppIcon(Icons.close_rounded),
                    onPressed: () => unawaited(controller.close()),
                  ),
                ],
              ),
              if (player != null)
                ValueListenableBuilder<VideoPlayerValue>(
                  valueListenable: player,
                  builder: (context, value, _) => Directionality(
                    textDirection: TextDirection.ltr,
                    child: LinearProgressIndicator(
                      minHeight: 2,
                      value: value.duration.inMilliseconds == 0
                          ? 0
                          : value.position.inMilliseconds /
                                value.duration.inMilliseconds,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full player: artwork, seek bar, transport controls and playlist.
class _AudioPlayerSheet extends ConsumerWidget {
  const _AudioPlayerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.watch(audioPlayerProvider);
    final track = controller.track;
    if (track == null) return const SizedBox.shrink();
    if (!track.isVoice) unawaited(controller.loadCover(track.mediaId));
    final scheme = Theme.of(context).colorScheme;
    final player = controller.player;
    Color tint(bool on) => on ? scheme.primary : scheme.onSurfaceVariant;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: Column(
        children: [
          Expanded(
            child: FutureBuilder<List<MediaResource>>(
              future: controller.playlist(),
              builder: (context, snapshot) => ListView(
                children: [
                  for (final item in snapshot.data ?? <MediaResource>[])
                    ListTile(
                      selected: controller.isCurrent(item.id),
                      // Built lazily, so only rows on screen fetch a cover.
                      leading: Builder(
                        builder: (_) {
                          if (!item.isVoice) {
                            unawaited(controller.loadCover(item.id));
                          }
                          return _Cover(
                            bytes: controller.covers[item.id],
                            size: 44,
                            fallback: controller.isCurrent(item.id)
                                ? Icons.graphic_eq_rounded
                                : Icons.play_arrow_rounded,
                          );
                        },
                      ),
                      title: Text(
                        audioResourceTitle(l10n, item),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(formatMediaSize(l10n, item.size)),
                      onTap: () => unawaited(controller.toggleResource(item)),
                    ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    _Cover(
                      bytes: controller.covers[track.mediaId],
                      size: 56,
                      fallback: track.isVoice
                          ? Icons.mic_rounded
                          : Icons.music_note_rounded,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        audioTrackTitle(l10n, track),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: () => unawaited(controller.cycleSpeed()),
                      child: Text(
                        '${controller.speed.toString().replaceAll('.0', '')}X',
                      ),
                    ),
                  ],
                ),
                if (player != null)
                  _AudioProgress(controller: controller, player: player),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        color: tint(controller.repeatMode > 0),
                        icon: Icon(
                          controller.repeatMode == 2
                              ? Icons.repeat_one_rounded
                              : Icons.repeat_rounded,
                        ),
                        onPressed: controller.cycleRepeat,
                      ),
                      IconButton(
                        iconSize: 36,
                        icon: const Icon(Icons.skip_previous_rounded),
                        onPressed: () => unawaited(controller.skip(-1)),
                      ),
                      _AudioPlayButton(
                        loading: controller.isLoading,
                        failed: controller.hasError,
                        player: player,
                        size: 56,
                        onPressed: controller.isLoading
                            ? null
                            : () => unawaited(controller.toggle()),
                      ),
                      IconButton(
                        iconSize: 36,
                        icon: const Icon(Icons.skip_next_rounded),
                        onPressed: () => unawaited(controller.skip(1)),
                      ),
                      IconButton(
                        color: tint(controller.shuffle),
                        icon: const Icon(Icons.shuffle_rounded),
                        onPressed: controller.toggleShuffle,
                      ),
                      _AudioMenu(controller: controller, track: track),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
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
    if (resource.isVoice) return VoiceMessageCard(resource: resource);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final controller = ref.watch(audioPlayerProvider);
    controller.known[resource.id] = resource;
    unawaited(controller.loadCover(resource.id));
    final current = controller.isCurrent(resource.id);
    final loading = current && controller.isLoading;
    final failed = current && controller.hasError;
    final player = current ? controller.player : null;
    final ink =
        DefaultTextStyle.of(context).style.color ?? theme.colorScheme.onSurface;
    final onInk = ink.computeLuminance() > 0.5
        ? theme.colorScheme.primary
        : Colors.white;
    final total = resource.duration == null
        ? controller.durations[resource.id]
        : Duration(seconds: resource.duration!.round());
    // Keeps a Persian size label intact inside the left-to-right card.
    final sizeLabel = '\u2068${formatMediaSize(l10n, resource.size)}\u2069';
    final small = theme.textTheme.bodySmall?.copyWith(
      color: ink.withValues(alpha: 0.7),
    );

    Widget circle(bool playing) => Material(
      color: ink,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: loading
            ? null
            : () => unawaited(controller.toggleResource(resource)),
        child: Ink(
          width: 46,
          height: 46,
          decoration: controller.covers[resource.id] == null
              ? null
              : BoxDecoration(
                  image: DecorationImage(
                    image: MemoryImage(controller.covers[resource.id]!),
                    fit: BoxFit.cover,
                    onError: (_, _) {},
                    colorFilter: const ColorFilter.mode(
                      Colors.black38,
                      BlendMode.darken,
                    ),
                  ),
                ),
          child: loading
              ? Padding(
                  padding: const EdgeInsets.all(13),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: onInk,
                  ),
                )
              : Icon(
                  failed
                      ? Icons.refresh_rounded
                      : playing
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: controller.covers[resource.id] == null
                      ? onInk
                      : Colors.white,
                  size: 30,
                ),
        ),
      ),
    );

    Widget row(VideoPlayerValue? value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          circle(value?.isPlaying ?? false),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The name plays and pauses like the round button.
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: loading
                        ? null
                        : () => unawaited(controller.toggleResource(resource)),
                    child: Text(
                      audioResourceTitle(l10n, resource),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (value != null && value.duration > Duration.zero) ...[
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 2,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 5,
                        ),
                        overlayShape: SliderComponentShape.noOverlay,
                      ),
                      child: SizedBox(
                        height: 16,
                        child: Slider(
                          activeColor: ink,
                          inactiveColor: ink.withValues(alpha: 0.25),
                          value:
                              (value.position.inMilliseconds /
                                      value.duration.inMilliseconds)
                                  .clamp(0.0, 1.0),
                          onChanged: (x) =>
                              unawaited(controller.seek(value.duration * x)),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    '${_formatAudioTime(value.position)} / ${_formatAudioTime(value.duration)} · $sizeLabel',
                    style: small,
                  ),
                ] else
                  Text(
                    failed
                        ? l10n.mediaPlaybackUnavailable
                        : [
                            if (total != null) _formatAudioTime(total),
                            sizeLabel,
                          ].join(' · '),
                    style: small,
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    // Cover first, then the text, whatever the app language is.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: player == null
          ? row(null)
          : ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: player,
              builder: (context, value, _) => row(value),
            ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({
    required this.bytes,
    required this.size,
    required this.fallback,
  });

  final Uint8List? bytes;
  final double size;
  final IconData fallback;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final icon = ColoredBox(
      color: scheme.primaryContainer,
      child: Icon(fallback, color: scheme.onPrimaryContainer),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 5),
      child: SizedBox.square(
        dimension: size,
        child: bytes == null
            ? icon
            : Image.memory(
                bytes!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => icon,
              ),
      ),
    );
  }
}

class _AudioMenu extends ConsumerWidget {
  const _AudioMenu({required this.controller, required this.track});

  final AudioPlayerController controller;
  final AudioTrack track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final actions = controller.chatActions;
    final inChat = actions != null && actions.isAlive();
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (choice) async {
        final id = track.mediaId;
        if (choice == 'save') {
          final messenger = ScaffoldMessenger.maybeOf(context);
          try {
            await ref.read(mediaClientProvider).save(id);
          } catch (_) {
            messenger?.showSnackBar(
              SnackBar(content: Text(l10n.mediaPlaybackUnavailable)),
            );
          }
          return;
        }
        Navigator.of(context).pop();
        if (choice == 'show') {
          actions?.showInChat(id);
        } else {
          actions?.forward(id);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'save', child: Text(fa ? 'ذخیره' : 'Save')),
        PopupMenuItem(
          value: 'show',
          enabled: inChat,
          child: Text(fa ? 'مشاهده در چت' : 'Show in chat'),
        ),
        PopupMenuItem(
          value: 'forward',
          enabled: inChat,
          child: Text(l10n.chatForward),
        ),
      ],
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
        Duration timeAt(double progress) => Duration(
          milliseconds: (progress.clamp(0.0, 1.0) * totalMs).round(),
        );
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
                increasedValue: _formatAudioTime(timeAt(fraction + step)),
                decreasedValue: _formatAudioTime(timeAt(fraction - step)),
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
