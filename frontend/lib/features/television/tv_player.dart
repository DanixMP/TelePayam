import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class TvPlayer extends StatefulWidget {
  const TvPlayer({required this.url, required this.onError, super.key});
  final Uri url;
  final VoidCallback onError;

  @override
  State<TvPlayer> createState() => _TvPlayerState();
}

class _TvPlayerState extends State<TvPlayer> {
  late final player = VideoPlayerController.networkUrl(
    widget.url,
    formatHint: VideoFormat.hls,
  );

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await player.initialize();
      if (mounted) await player.play();
    } catch (_) {
      if (mounted) widget.onError();
    }
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: player,
    builder: (context, value, _) {
      if (value.hasError) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onError();
        });
      }
      if (!value.isInitialized)
        return const Center(child: CircularProgressIndicator());
      return Stack(
        alignment: Alignment.center,
        children: [
          VideoPlayer(player),
          IconButton.filledTonal(
            icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
            onPressed: () => value.isPlaying ? player.pause() : player.play(),
          ),
        ],
      );
    },
  );
}
