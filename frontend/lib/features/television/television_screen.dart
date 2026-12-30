import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/config/app_config.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/calls/calls_feature.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

import 'tv_player.dart' if (dart.library.js_interop) 'tv_player_web.dart';

class TelevisionScreen extends ConsumerStatefulWidget {
  const TelevisionScreen({super.key});
  static const path = '/home/tv';

  @override
  ConsumerState<TelevisionScreen> createState() => _TelevisionScreenState();
}

class _TelevisionScreenState extends ConsumerState<TelevisionScreen> {
  Uri? _stream;
  bool _loading = false;
  bool _failed = false;
  int _request = 0;
  Timer? _expiry;

  void _stop({bool failed = false}) {
    _expiry?.cancel();
    _request++;
    setState(() {
      _loading = false;
      _stream = null;
      _failed = failed;
    });
  }

  Future<void> _play() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final response = await ref.read(apiClientProvider).post('/tv/playback');
      if (!mounted || request != _request) return;
      final path = response.data!['path'] as String;
      setState(() {
        _stream = Uri.parse('${AppConfig.apiBaseUrl}$path');
        _loading = false;
      });
      _expiry = Timer(const Duration(minutes: 14), _stop);
    } catch (_) {
      if (mounted && request == _request) _stop(failed: true);
    }
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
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
    return Scaffold(
      appBar: IslandAppBar(
        title: Text(l10n.television),
        leading: IconButton(
          icon: const AppIcon(Icons.arrow_back_rounded),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => context.go('/home'),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: ColoredBox(
                        color: Colors.black,
                        child: _stream != null
                            ? TvPlayer(
                                url: _stream!,
                                onError: () => _stop(failed: true),
                              )
                            : Center(
                                child: _loading
                                    ? const CircularProgressIndicator()
                                    : FilledButton.icon(
                                        onPressed: busy || playingAudio
                                            ? null
                                            : _play,
                                        icon: const AppIcon(
                                          Icons.play_arrow_rounded,
                                        ),
                                        label: Text(l10n.tvPlay),
                                      ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(l10n.tvChannel, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    _failed
                        ? l10n.tvError
                        : busy || playingAudio
                        ? l10n.tvPaused
                        : l10n.tvSample,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: _failed
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
