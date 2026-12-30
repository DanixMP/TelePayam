import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

Stream<void> get fullscreenExit => const Stream.empty();

Future<void> setTvFullscreen(bool enable) =>
    SystemChrome.setEnabledSystemUIMode(
      enable ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );

class TvSurface extends StatefulWidget {
  const TvSurface({
    required this.url,
    required this.muted,
    required this.onState,
    required this.onError,
    super.key,
  });

  final Uri url;
  final bool muted;
  final void Function(bool playing, bool buffering) onState;
  final VoidCallback onError;

  @override
  State<TvSurface> createState() => TvSurfaceState();
}

class TvSurfaceState extends State<TvSurface> {
  late final player = VideoPlayerController.networkUrl(
    widget.url,
    formatHint: VideoFormat.hls,
  );

  @override
  void initState() {
    super.initState();
    player.addListener(_changed);
    _start();
  }

  Future<void> _start() async {
    try {
      await player.initialize();
      if (!mounted) return;
      await player.setVolume(widget.muted ? 0 : 1);
      if (mounted) await player.play();
    } catch (_) {
      if (mounted) widget.onError();
    }
  }

  void _changed() {
    if (!mounted) return;
    final value = player.value;
    if (value.hasError) {
      widget.onError();
    } else if (value.isInitialized) {
      widget.onState(value.isPlaying, value.isBuffering);
    }
  }

  Future<void> toggle() =>
      player.value.isPlaying ? player.pause() : player.play();

  @override
  void didUpdateWidget(TvSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.muted != widget.muted) player.setVolume(widget.muted ? 0 : 1);
  }

  @override
  void dispose() {
    player.removeListener(_changed);
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: player,
    builder: (context, value, _) => !value.isInitialized
        ? const SizedBox.shrink()
        : Center(
            child: AspectRatio(
              aspectRatio: value.aspectRatio,
              child: VideoPlayer(player),
            ),
          ),
  );
}
