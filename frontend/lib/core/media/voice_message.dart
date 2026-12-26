import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/media_client.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:video_player/video_player.dart';

String formatVoiceTime(Duration duration) {
  final seconds = duration.isNegative ? 0 : duration.inSeconds;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// Vertical loudness bars; the part before [progress] is highlighted.
class WaveformPainter extends CustomPainter {
  const WaveformPainter({
    required this.values,
    required this.color,
    required this.playedColor,
    this.progress = 0,
  });

  /// 0..1 each.
  final List<double> values;
  final double progress;
  final Color color;
  final Color playedColor;

  static const step = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final count = (size.width / step).floor();
    if (count <= 0) return;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5;
    for (var i = 0; i < count; i++) {
      var value = 0.0;
      if (values.isNotEmpty) {
        final from = i * values.length ~/ count;
        final to = max(from + 1, (i + 1) * values.length ~/ count);
        value = values.sublist(from, min(to, values.length)).reduce(max);
      }
      final height = 1 + value * (size.height - 4);
      final x = i * step + step / 2;
      paint.color = (i + 0.5) / count <= progress ? playedColor : color;
      canvas.drawLine(
        Offset(x, (size.height - height) / 2),
        Offset(x, (size.height + height) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(WaveformPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.playedColor != playedColor ||
      !identical(old.values, values);
}

/// Telegram-style voice note: round play button, seekable waveform, duration
/// and a dot until the note has been listened to.
class VoiceMessageCard extends ConsumerWidget {
  const VoiceMessageCard({required this.resource, super.key});

  final MediaResource resource;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final controller = ref.watch(audioPlayerProvider);
    controller.known[resource.id] = resource;
    final current = controller.isCurrent(resource.id);
    final loading = current && controller.isLoading;
    final failed = current && controller.hasError;
    final player = current && !loading ? controller.player : null;
    final unheard =
        !resource.listened && !controller.listened.contains(resource.id);
    final ink =
        DefaultTextStyle.of(context).style.color ?? theme.colorScheme.onSurface;
    final onInk = ink.computeLuminance() > 0.5
        ? theme.colorScheme.primary
        : Colors.white;
    final total = Duration(
      milliseconds: ((resource.duration ?? 0) * 1000).round(),
    );
    final values = [for (final bar in resource.waveform) bar / 31];
    // Longer notes get a wider bubble, up to about thirty seconds.
    final width = 110 + 100 * (total.inSeconds / 30).clamp(0.0, 1.0);

    Widget content(VideoPlayerValue? value) {
      final playing = value?.isPlaying ?? false;
      final position = value?.position ?? Duration.zero;
      // Browser recordings may report no usable length, so trust the server's.
      final length = total > Duration.zero
          ? total
          : value?.duration ?? Duration.zero;
      final progress = length > Duration.zero
          ? (position.inMilliseconds / length.inMilliseconds).clamp(0.0, 1.0)
          : 0.0;

      void seek(BuildContext box, Offset local) {
        final size = box.size;
        if (player == null || size == null || size.width <= 0) return;
        final fraction = (local.dx / size.width).clamp(0.0, 1.0);
        unawaited(controller.seek(length * fraction));
      }

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        // Audio timelines run left to right in every language.
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                button: true,
                label: playing ? l10n.mediaPause : l10n.mediaPlay,
                child: Material(
                  color: ink,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: loading
                        ? null
                        : () => unawaited(controller.toggleResource(resource)),
                    child: SizedBox.square(
                      dimension: 46,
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
                              color: onInk,
                              size: 30,
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: SizedBox(
                  width: width,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Builder(
                        builder: (box) => GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (details) {
                            if (player == null) {
                              unawaited(controller.toggleResource(resource));
                            } else {
                              seek(box, details.localPosition);
                            }
                          },
                          // Only the playing note claims horizontal drags, so
                          // swipe-to-reply keeps working on the others.
                          onHorizontalDragUpdate: player == null
                              ? null
                              : (details) => seek(box, details.localPosition),
                          child: CustomPaint(
                            size: const Size(double.infinity, 24),
                            painter: WaveformPainter(
                              values: values,
                              progress: progress,
                              color: ink.withValues(alpha: 0.3),
                              playedColor: ink,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              failed
                                  ? l10n.mediaPlaybackUnavailable
                                  : formatVoiceTime(
                                      current ? position : length,
                                    ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: ink.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                          if (unheard) ...[
                            const SizedBox(width: 6),
                            Icon(Icons.circle, size: 8, color: ink),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return player == null
        ? content(null)
        : ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: player,
            builder: (context, value, _) => content(value),
          );
  }
}
