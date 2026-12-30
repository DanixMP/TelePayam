import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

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

class TvPlayer extends StatefulWidget {
  const TvPlayer({required this.url, required this.onError, super.key});
  final Uri url;
  final VoidCallback onError;

  @override
  State<TvPlayer> createState() => _TvPlayerState();
}

class _TvPlayerState extends State<TvPlayer> {
  _Hls? _hls;
  web.HTMLVideoElement? _video;

  void _attach(Object element) {
    if (!mounted) return;
    final video = element as web.HTMLVideoElement;
    _video = video;
    video
      ..controls = true
      ..autoplay = true
      ..muted = true
      ..playsInline = true
      ..style.width = '100%'
      ..style.height = '100%';
    video.onError.listen((_) {
      if (mounted) widget.onError();
    });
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

  @override
  void dispose() {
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
