import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/core/media/playback_native.dart'
    if (dart.library.js_interop) 'package:university_messenger/core/media/playback_web.dart';
import 'package:university_messenger/core/media/playback_source.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:video_player/video_player.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

class MediaPlayback extends StatefulWidget {
  const MediaPlayback({required this.loadBytes, required this.mime, super.key});

  final Future<Uint8List> Function() loadBytes;
  final String mime;

  @override
  State<MediaPlayback> createState() => _MediaPlaybackState();
}

class _MediaPlaybackState extends State<MediaPlayback> {
  Future<VideoPlayerController>? _ready;
  PlaybackSource? _source;
  Uint8List? _bytes;
  var _openingExternal = false;
  var _playbackFailed = false;

  Future<VideoPlayerController> _load() async {
    final bytes = _bytes ??= await widget.loadBytes();
    if (!mounted) throw StateError('Media viewer closed');
    final source = await preparePlayback(bytes, widget.mime);
    if (!mounted) {
      await _release(source);
      throw StateError('Media viewer closed');
    }
    _source = source;
    try {
      await source.player.initialize().timeout(const Duration(seconds: 12));
      if (!source.player.value.isInitialized) {
        throw StateError('The platform could not open this media');
      }
      return source.player;
    } catch (_) {
      if (_source == source) {
        _source = null;
        unawaited(_release(source));
      }
      rethrow;
    }
  }

  Future<void> _release(PlaybackSource source) async {
    try {
      await source.player.dispose().timeout(const Duration(seconds: 3));
    } catch (_) {
      // Platform creation can fail before the player is ready to dispose.
    }
    try {
      await source.release();
    } catch (_) {
      // Some players keep their temporary file open while they shut down.
    }
  }

  @override
  void dispose() {
    final source = _source;
    _source = null;
    if (source != null) unawaited(_release(source));
    super.dispose();
  }

  Future<void> _runControl(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => _playbackFailed = true);
    }
  }

  Future<void> _openExternal(Uint8List bytes) async {
    if (_openingExternal) return;
    setState(() => _openingExternal = true);
    try {
      await openExternalPlayback(bytes, widget.mime);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.mediaPlaybackUnavailable)),
        );
      }
    } finally {
      if (mounted) setState(() => _openingExternal = false);
    }
  }

  Widget _unavailable(BuildContext context) {
    final l10n = context.l10n;
    final bytes = _bytes;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              bytes == null
                  ? l10n.mediaPlaybackUnavailable
                  : l10n.mediaFormatUnavailable,
              textAlign: TextAlign.center,
            ),
            if (bytes == null)
              shadcn.GhostButton(
                onPressed: () => setState(() => _ready = null),
                child: Text(l10n.retry),
              )
            else if (supportsExternalPlayback)
              shadcn.GhostButton(
                onPressed: _openingExternal ? null : () => _openExternal(bytes),
                child: Text(l10n.mediaOpenInPlayer),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _ready ??= _load(),
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: shadcn.CircularProgressIndicator());
      }
      if (snapshot.hasError || _playbackFailed) return _unavailable(context);
      final player = snapshot.data!;
      final video = widget.mime.startsWith('video/');
      return ValueListenableBuilder(
        valueListenable: player,
        child: video
            ? AspectRatio(
                aspectRatio: player.value.aspectRatio,
                child: VideoPlayer(player),
              )
            : const AppIcon(
                Icons.graphic_eq_rounded,
                size: AppIconSize.display,
              ),
        builder: (context, value, media) {
          if (value.hasError) return _unavailable(context);
          return Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Center(child: media),
                      if (value.isBuffering)
                        const shadcn.CircularProgressIndicator(),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: PlaybackControls(
                    position: value.position,
                    duration: value.duration,
                    isPlaying: value.isPlaying,
                    onToggle: () => _runControl(
                      value.isPlaying ? player.pause : player.play,
                    ),
                    onSeek: (position) =>
                        _runControl(() => player.seekTo(position)),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

class PlaybackControls extends StatelessWidget {
  const PlaybackControls({
    required this.position,
    required this.duration,
    required this.isPlaying,
    required this.onToggle,
    required this.onSeek,
    super.key,
  });

  final Duration position;
  final Duration duration;
  final bool isPlaying;
  final VoidCallback onToggle;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final totalMs = duration.inMilliseconds;
    final canSeek = totalMs > 0;
    final elapsedMs = canSeek ? position.inMilliseconds.clamp(0, totalMs) : 0;
    final fraction = canSeek ? elapsedMs / totalMs : 0.0;
    const step = 0.01;
    Duration timeAt(double progress) =>
        Duration(milliseconds: (progress.clamp(0.0, 1.0) * totalMs).round());
    void seek(double progress) => onSeek(timeAt(progress));

    final elapsed = _time(Duration(milliseconds: elapsedMs));
    return ToolbarIsland(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 2, 16, 2),
        child: Row(
          spacing: 10,
          children: [
            AppIconButton(
              style: const shadcn.ButtonStyle.primary(
                shape: shadcn.ButtonShape.circle,
                density: shadcn.ButtonDensity.icon,
              ),
              tooltip: isPlaying ? l10n.mediaPause : l10n.mediaPlay,
              icon: AppIcon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
              onPressed: onToggle,
            ),
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Semantics(
                  label: l10n.mediaPlaybackPosition,
                  slider: true,
                  enabled: canSeek,
                  value: elapsed,
                  increasedValue: _time(timeAt(fraction + step)),
                  decreasedValue: _time(timeAt(fraction - step)),
                  onIncrease: canSeek ? () => seek(fraction + step) : null,
                  onDecrease: canSeek ? () => seek(fraction - step) : null,
                  child: shadcn.Slider(
                    value: shadcn.SliderValue.single(fraction),
                    increaseStep: step,
                    decreaseStep: step,
                    enabled: canSeek,
                    onChangeEnd: (value) => seek(value.value),
                  ),
                ),
              ),
            ),
            Text(
              '$elapsed / ${_time(duration)}',
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }

  String _time(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
