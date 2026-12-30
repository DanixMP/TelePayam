import 'dart:async';

import 'package:flutter/material.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/swm_icon.dart';
import 'package:university_messenger/features/television/tv_surface.dart'
    if (dart.library.js_interop) 'package:university_messenger/features/television/tv_surface_web.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class TvPlayer extends StatefulWidget {
  const TvPlayer({
    required this.url,
    required this.loading,
    required this.canPlay,
    required this.fullscreen,
    required this.onFullscreen,
    required this.onPlay,
    required this.onError,
    super.key,
  });

  final Uri? url;
  final bool loading;
  final bool canPlay;
  final bool fullscreen;
  final VoidCallback onFullscreen;
  final VoidCallback onPlay;
  final VoidCallback onError;

  @override
  State<TvPlayer> createState() => _TvPlayerState();
}

class _TvPlayerState extends State<TvPlayer> {
  GlobalKey<TvSurfaceState> _surface = GlobalKey();
  Timer? _hide;
  bool _visible = true;
  bool _playing = false;
  bool _buffering = false;
  bool _muted = true;
  String _quality = 'auto';
  late final StreamSubscription<void> _fullscreenExit;

  @override
  void initState() {
    super.initState();
    _fullscreenExit = fullscreenExit.listen((_) {
      if (mounted && widget.fullscreen) widget.onFullscreen();
    });
  }

  Uri get _source {
    final url = widget.url!;
    if (_quality == 'auto') return url;
    return url.replace(
      path: url.path.replaceFirst('master.m3u8', '$_quality.m3u8'),
    );
  }

  void _showControls() {
    _hide?.cancel();
    if (!_visible) setState(() => _visible = true);
    if (_playing && !_buffering) {
      _hide = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _visible = false);
      });
    }
  }

  void _stateChanged(bool playing, bool buffering) {
    if (!mounted || (_playing == playing && _buffering == buffering)) return;
    setState(() {
      _playing = playing;
      _buffering = buffering;
    });
    _showControls();
  }

  void _resetSurface() {
    _hide?.cancel();
    _surface = GlobalKey();
    _playing = false;
    _visible = true;
    _buffering = widget.url != null;
  }

  @override
  void didUpdateWidget(TvPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _resetSurface();
    if (oldWidget.fullscreen != widget.fullscreen) {
      if (!widget.fullscreen) setTvFullscreen(false);
      _showControls();
    }
  }

  @override
  void dispose() {
    _fullscreenExit.cancel();
    if (widget.fullscreen) setTvFullscreen(false);
    _hide?.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    _showControls();
    try {
      await _surface.currentState?.toggle();
    } catch (_) {
      if (mounted) widget.onError();
    }
  }

  Future<void> _chooseQuality() async {
    _hide?.cancel();
    final l10n = context.l10n;
    final selected = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  l10n.tvQuality,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final value in ['auto', '360p', '480p', '720p'])
                ListTile(
                  selected: _quality == value,
                  title: Text(value == 'auto' ? l10n.tvAuto : value),
                  trailing: _quality == value
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => Navigator.pop(context, value),
                ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (selected != null && selected != _quality) {
      setState(() {
        _quality = selected;
        _resetSurface();
      });
    }
    _showControls();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final active = widget.url != null;
    final waiting = widget.loading || _buffering;
    return ClipRRect(
      borderRadius: BorderRadius.circular(
        widget.fullscreen ? 0 : AppRadius.surface,
      ),
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          alignment: Alignment.center,
          children: [
            if (!active)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      Color.alphaBlend(
                        theme.colorScheme.primary.withValues(alpha: .34),
                        const Color(0xff122137),
                      ),
                      const Color(0xff101b2e),
                      const Color(0xff080f1b),
                    ],
                  ),
                ),
                child: CustomPaint(
                  painter: _SignalPainter(theme.colorScheme.primary),
                ),
              )
            else ...[
              TvSurface(
                key: _surface,
                url: _source,
                muted: _muted,
                onState: _stateChanged,
                onError: widget.onError,
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _showControls,
                onDoubleTap: _toggle,
              ),
            ],
            if (waiting)
              Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                  semanticsLabel: l10n.tvConnecting,
                ),
              ),
            if (!active && !waiting && widget.canPlay)
              Center(
                child: FilledButton.icon(
                  onPressed: widget.onPlay,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, AppSizes.button),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  icon: const SwmIcon('play', size: AppIconSize.md),
                  label: Text(l10n.tvPlay),
                ),
              )
            else if (active && _visible)
              Align(
                alignment: Alignment.bottomCenter,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xd9000000)],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 20, 6, 4),
                    child: Row(
                      children: [
                        _control(
                          _playing ? 'pause' : 'play',
                          _playing ? l10n.tvPause : l10n.tvResume,
                          _toggle,
                        ),
                        _control(
                          _muted ? 'sound-0' : 'sound-2',
                          _muted ? l10n.tvUnmute : l10n.tvMute,
                          () {
                            setState(() => _muted = !_muted);
                            _showControls();
                          },
                        ),
                        const Spacer(),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _chooseQuality,
                          child: Text(
                            _quality == 'auto' ? l10n.tvAuto : _quality,
                          ),
                        ),
                        _control(
                          widget.fullscreen ? 'cross' : 'fullscreen',
                          widget.fullscreen
                              ? l10n.tvExitFullscreen
                              : l10n.tvFullscreen,
                          () {
                            if (!widget.fullscreen) setTvFullscreen(true);
                            widget.onFullscreen();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _control(String icon, String label, VoidCallback action) => IconButton(
    tooltip: label,
    onPressed: action,
    icon: SwmIcon(icon, color: Colors.white),
  );
}

class _SignalPainter extends CustomPainter {
  const _SignalPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .5, size.height * .5);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 1; i <= 5; i++) {
      paint.color = color.withValues(alpha: .23 - i * .03);
      canvas.drawCircle(center, size.height * (.23 + i * .14), paint);
    }
  }

  @override
  bool shouldRepaint(_SignalPainter oldDelegate) => color != oldDelegate.color;
}
