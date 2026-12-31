import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/config/app_config.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/core/widgets/swm_icon.dart';
import 'package:university_messenger/features/calls/calls_feature.dart';
import 'package:university_messenger/features/television/tv_library.dart';
import 'package:university_messenger/features/television/tv_player.dart';
import 'package:university_messenger/features/television/tv_programming.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

final tvFullscreenProvider = StateProvider.autoDispose<bool>((_) => false);

class TelevisionScreen extends ConsumerStatefulWidget {
  const TelevisionScreen({super.key});
  static const path = '/home/tv';

  @override
  ConsumerState<TelevisionScreen> createState() => _TelevisionScreenState();
}

class _TelevisionScreenState extends ConsumerState<TelevisionScreen> {
  final _playerKey = GlobalKey();
  final _scroll = ScrollController();
  TvProgramming? _programming;
  Uri? _stream;
  bool _loading = false;
  bool _failed = false;
  bool _guideFailed = false;
  int _request = 0;
  int _guideRequest = 0;
  String? _videoId;
  String? _videoTitle;
  Timer? _renewal;
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    _loadGuide();
  }

  Future<void> _loadGuide() async {
    final request = ++_guideRequest;
    _refresh?.cancel();
    try {
      final result = await ref.read(apiClientProvider).get('/tv/home');
      if (!mounted || request != _guideRequest) return;
      final guide = TvProgramming.fromJson(result.data!);
      setState(() {
        _guideFailed = false;
        _programming = guide;
      });
      final current = guide.current;
      final next =
          current?.start.add(current.duration) ??
          guide.upcoming.firstOrNull?.start;
      final delay = next?.difference(guide.now) ?? const Duration(seconds: 30);
      _refresh = Timer(
        Duration(milliseconds: (delay.inMilliseconds + 300).clamp(1000, 30000)),
        _loadGuide,
      );
    } catch (_) {
      if (!mounted || request != _guideRequest) return;
      setState(() => _guideFailed = true);
      _refresh = Timer(const Duration(seconds: 15), _loadGuide);
    }
  }

  void _fullscreen(bool value) {
    ref.read(tvFullscreenProvider.notifier).state = value;
  }

  void _stop({bool failed = false}) {
    _renewal?.cancel();
    _request++;
    _fullscreen(false);
    setState(() {
      _loading = false;
      _stream = null;
      _failed = failed;
    });
  }

  Future<void> _play() async {
    _renewal?.cancel();
    final request = ++_request;
    setState(() {
      _loading = _stream == null;
      _failed = false;
    });
    try {
      final response = await ref.read(apiClientProvider).post('/tv/playback');
      if (!mounted || request != _request) return;
      var path = response.data!['path'] as String;
      if (_videoId != null) {
        path = path.replaceFirst(
          '/tv/master.m3u8',
          '/tv/vod/$_videoId/master.m3u8',
        );
      }
      setState(() {
        _stream = Uri.parse('${AppConfig.apiBaseUrl}$path');
        _loading = false;
      });
      _renewal = Timer(const Duration(minutes: 14), _play);
    } catch (_) {
      if (mounted && request == _request) _stop(failed: true);
    }
  }

  void _selectVideo(String? id, String? title) {
    _videoId = id;
    _videoTitle = title;
    _stream = null;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    if (id == null) _loadGuide();
    _play();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _refresh?.cancel();
    _renewal?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fullscreen = ref.watch(tvFullscreenProvider);
    final busy = ref.watch(
      callControllerProvider.select((controller) {
        final state = controller.state;
        return state.currentCall?.isOngoing == true ||
            state.incomingCall != null;
      }),
    );
    final audio = ref.watch(audioPlayerProvider).player;
    final playingAudio = audio?.value.isPlaying == true;
    if ((busy || playingAudio) && (_stream != null || _loading)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _stop();
      });
    }
    final guide = _programming;
    final canPlay =
        !busy &&
        !playingAudio &&
        (_videoId != null || guide?.current != null || _guideFailed);
    final returnLive = _videoId == null ? null : () => _selectVideo(null, null);
    final player = TvPlayer(
      key: _playerKey,
      url: _stream,
      loading: _loading || (_videoId == null && guide == null && !_guideFailed),
      onReturnLive: returnLive,
      canPlay: canPlay,
      fullscreen: fullscreen,
      onFullscreen: () => _fullscreen(!fullscreen),
      onPlay: _play,
      onError: () => _stop(failed: true),
    );
    return PopScope(
      canPop: !fullscreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && fullscreen) _fullscreen(false);
      },
      child: Scaffold(
        backgroundColor: fullscreen ? Colors.black : null,
        appBar: fullscreen
            ? null
            : IslandAppBar(
                title: Text(l10n.television),
                leading: AppBackButton(onPressed: () => context.go('/home')),
                actions: [
                  AppIconButton(
                    tooltip: l10n.refresh,
                    icon: const SwmIcon('refresh'),
                    onPressed: _loadGuide,
                  ),
                ],
              ),
        body: SafeArea(
          child: fullscreen
              ? player
              : SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(AppSpacing.page),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth >= 820;
                          final content = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AspectRatio(aspectRatio: 16 / 9, child: player),
                              const SizedBox(height: AppSpacing.lg),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _videoTitle ?? l10n.tvChannel,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                  ),
                                  if (returnLive != null)
                                    TextButton.icon(
                                      onPressed: busy || playingAudio
                                          ? null
                                          : returnLive,
                                      icon: const SwmIcon(
                                        'screen',
                                        size: AppIconSize.md,
                                      ),
                                      label: Text(l10n.tvReturnLive),
                                    ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              if (_failed ||
                                  (_videoId == null && _guideFailed) ||
                                  busy ||
                                  playingAudio ||
                                  (_videoId == null &&
                                      guide != null &&
                                      guide.current == null))
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                  child: Text(
                                    _failed
                                        ? l10n.tvError
                                        : busy || playingAudio
                                        ? l10n.tvPaused
                                        : _guideFailed
                                        ? l10n.tvUnavailable
                                        : l10n.tvOffAir,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: _failed || _guideFailed
                                              ? Theme.of(context)
                                                    .colorScheme
                                                    .error
                                              : Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                        ),
                                  ),
                                ),
                              if (_videoId == null && guide?.current != null)
                                TvOnAir(programming: guide!),
                              const SizedBox(height: AppSpacing.xl),
                              TvLibrary(onVideo: _selectVideo),
                            ],
                          );
                          if (_videoId != null ||
                              guide == null ||
                              guide.upcoming.isEmpty) {
                            return content;
                          }
                          final next = TvUpcoming(programmes: guide.upcoming);
                          if (!wide) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                content,
                                const SizedBox(height: AppSpacing.xl),
                                next,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: content),
                              const SizedBox(width: AppSpacing.xl),
                              SizedBox(width: 320, child: next),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
