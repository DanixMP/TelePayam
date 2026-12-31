import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

Future<void> setTvFullscreen(bool enable) async {
  if (!web.document.fullscreenEnabled) return;
  try {
    if (enable) {
      await web.document.documentElement?.requestFullscreen().toDart;
    } else if (web.document.fullscreenElement != null) {
      await web.document.exitFullscreen().toDart;
    }
  } catch (_) {
    // Browsers can reject fullscreen in an embedded view. Keep the in-app view.
  }
}

Stream<void> get fullscreenExit => web
    .EventStreamProviders
    .fullscreenChangeEvent
    .forTarget(web.document)
    .where((_) => web.document.fullscreenElement == null);

@JS('Hls')
extension type _Hls._(JSObject _) implements JSObject {
  external factory _Hls();
  external static bool isSupported();
  external void attachMedia(web.HTMLVideoElement video);
  external void loadSource(String url);
  external void on(String event, JSFunction callback);
  external void destroy();
}

extension type _HlsError._(JSObject _) implements JSObject {
  external bool get fatal;
}

class TvSurface extends StatefulWidget {
  const TvSurface({
    required this.url,
    required this.muted,
    required this.onState,
    required this.onError,
    required this.onPosition,
    required this.initialPosition,
    required this.autoplay,
    super.key,
  });

  final Uri url;
  final bool muted;
  final void Function(bool playing, bool buffering) onState;
  final VoidCallback onError;
  final ValueChanged<({Duration position, Duration duration})>? onPosition;
  final Duration initialPosition;
  final bool autoplay;

  @override
  State<TvSurface> createState() => TvSurfaceState();
}

class TvSurfaceState extends State<TvSurface> {
  _Hls? _hls;
  web.HTMLVideoElement? _video;
  final _subscriptions = <StreamSubscription<web.Event>>[];

  void _attach(Object element) {
    if (!mounted) return;
    final video = element as web.HTMLVideoElement;
    _video = video;
    video
      ..autoplay = widget.autoplay
      ..muted = widget.muted
      ..playsInline = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'contain'
      ..style.pointerEvents = 'none';
    _subscriptions.addAll([
      video.onCanPlay.listen((_) => widget.onState(!video.paused, false)),
      video.onEnded.listen((_) => widget.onState(false, false)),
      video.onPlaying.listen((_) => widget.onState(true, false)),
      video.onPause.listen((_) => widget.onState(false, false)),
      video.onWaiting.listen((_) => widget.onState(!video.paused, true)),
      video.onError.listen((_) => widget.onError()),
    ]);
    if (widget.onPosition != null) {
      void report() {
        if (!video.duration.isFinite || !video.currentTime.isFinite) return;
        widget.onPosition?.call((
          position: Duration(milliseconds: (video.currentTime * 1000).round()),
          duration: Duration(milliseconds: (video.duration * 1000).round()),
        ));
      }

      _subscriptions.addAll([
        video.onLoadedMetadata.listen((_) {
          if (widget.initialPosition > Duration.zero) {
            video.currentTime = widget.initialPosition.inMilliseconds / 1000;
          }
          report();
        }),
        video.onDurationChange.listen((_) => report()),
        video.onTimeUpdate.listen((_) => report()),
        video.onSeeked.listen((_) => report()),
      ]);
    }
    if (video.canPlayType('application/vnd.apple.mpegurl').isNotEmpty) {
      video.src = widget.url.toString();
    } else if (_Hls.isSupported()) {
      _hls = _Hls()
        ..on(
          'hlsError',
          ((JSString _, _HlsError error) {
            if (mounted && error.fatal) widget.onError();
          }).toJS,
        )
        ..attachMedia(video)
        ..loadSource(widget.url.toString());
    } else {
      widget.onError();
    }
  }

  Future<void> seek(Duration position) async {
    _video?.currentTime = position.inMilliseconds / 1000;
  }

  Future<void> toggle() async {
    final video = _video;
    if (video == null) return;
    if (video.paused) {
      if (video.ended) video.currentTime = 0;
      await video.play().toDart;
    } else {
      video.pause();
    }
  }

  @override
  void didUpdateWidget(TvSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_video != null) _video!.muted = widget.muted;
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _hls?.destroy();
    _video?.pause();
    _video?.removeAttribute('src');
    _video?.load();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      HtmlElementView.fromTagName(tagName: 'video', onElementCreated: _attach);
}
