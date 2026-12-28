import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:university_messenger/core/media/cover_art.dart';
import 'package:university_messenger/core/media/media_client.dart';
import 'package:university_messenger/core/media/playback_native.dart'
    if (dart.library.js_interop) 'package:university_messenger/core/media/playback_web.dart';
import 'package:university_messenger/core/media/playback_source.dart';
import 'package:university_messenger/core/storage/media_cache.dart';
import 'package:video_player/video_player.dart';

/// Metadata for the audio item currently owned by [AudioPlayerController].
class AudioTrack {
  const AudioTrack({
    required this.mediaId,
    required this.kind,
    required this.mime,
    required this.size,
    this.originalName,
    this.duration,
  });

  factory AudioTrack.fromResource(MediaResource resource) => AudioTrack(
    mediaId: resource.id,
    kind: resource.isVoice ? 'voice' : 'audio',
    mime: resource.mime,
    size: resource.size,
    originalName: resource.originalName,
    duration: resource.duration,
  );

  final String mediaId;
  final String kind;
  final String mime;
  final int size;
  final String? originalName;
  final double? duration;

  bool get isVoice => kind == 'voice';
}

typedef ChatAudioActions = ({
  bool Function() isAlive,
  void Function(String mediaId) showInChat,
  void Function(String mediaId) forward,
});

/// Keeps one audio track playing across routes and shell destinations.
class AudioPlayerController extends ChangeNotifier {
  AudioPlayerController(this._client);

  final MediaClient _client;
  AudioTrack? _track;
  PlaybackSource? _source;
  var _loading = false;
  var _failed = false;
  var _disposed = false;
  var _run = 0;

  /// Metadata of audio attachments already shown, by media id.
  final Map<String, MediaResource> known = {};

  /// Embedded covers of the tracks shown or opened so far, by media id.
  final Map<String, Uint8List> covers = {};

  /// Tracks whose cover was already asked for, with or without a result.
  final Set<String> _coverRequests = {};
  final Map<String, AudioTags> tags = {};
  final Map<String, Duration> durations = {};

  /// Voice notes marked as listened since the app started.
  final Set<String> listened = {};

  /// Chat callbacks for the playing track; null when its chat is unknown.
  ChatAudioActions? chatActions;
  ChatAudioActions? _visibleActions;
  List<String> _visible = const [];
  List<String> _queue = const [];
  var _speed = 1.0;
  var _repeat = 0; // 0: off, 1: all, 2: one
  var _shuffle = false;
  var _completed = false;

  double get speed => _speed;
  int get repeatMode => _repeat;
  bool get shuffle => _shuffle;

  /// Attachment ids of the open chat, oldest first.
  void setQueue(List<String> ids, ChatAudioActions actions) {
    _visible = ids;
    _visibleActions = actions;
    if (_track != null && ids.contains(_track!.mediaId)) {
      _queue = ids;
      chatActions = actions;
    }
  }

  /// Fetches the cover of a music track once. Safe to call while building:
  /// listeners are only told after the request has finished.
  Future<void> loadCover(String mediaId) async {
    if (covers.containsKey(mediaId) || !_coverRequests.add(mediaId)) return;
    try {
      final cover = await _client.cover(mediaId);
      if (cover == null || _disposed) return;
      covers[mediaId] = cover;
      notifyListeners();
    } catch (_) {
      // Offline or a server error: a later build asks again.
      _coverRequests.remove(mediaId);
    }
  }

  Future<List<MediaResource>> playlist() async {
    final current = _track;
    if (current == null) return const [];
    final items = await Future.wait(
      _queue.map((id) async {
        try {
          return await _client.metadata(id);
        } catch (_) {
          return null;
        }
      }),
    );
    return [
      for (final item in items)
        if (item != null && item.isAudio && item.isVoice == current.isVoice)
          item,
    ];
  }

  /// Moves [step] items through the queue. [auto] is set at end of track.
  Future<void> skip(int step, {bool auto = false}) async {
    final run = _run;
    final items = await playlist();
    if (run != _run || _disposed || items.isEmpty) return;
    final at = items.indexWhere((item) => item.id == _track?.mediaId);
    var next = at + step;
    if (_shuffle && items.length > 1) {
      next = (at + 1 + Random().nextInt(items.length - 1)) % items.length;
    } else if (next < 0 || next >= items.length) {
      if (auto && _repeat != 1) return;
      next %= items.length;
    }
    await _open(AudioTrack.fromResource(items[next]));
  }

  Future<void> cycleSpeed() async {
    _speed = _speed == 1.0 ? 1.5 : (_speed == 1.5 ? 2.0 : 1.0);
    notifyListeners();
    await _source?.player.setPlaybackSpeed(_speed);
  }

  void cycleRepeat() {
    _repeat = (_repeat + 1) % 3;
    unawaited(_source?.player.setLooping(_repeat == 2));
    notifyListeners();
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  AudioTrack? get track => _track;
  bool get isLoading => _loading;
  bool get hasError => _failed;
  VideoPlayerController? get player => _source?.player;

  bool isCurrent(String mediaId) => _track?.mediaId == mediaId;

  Future<void> toggleResource(MediaResource resource) async {
    if (resource.id == _track?.mediaId) {
      if (_loading) return;
      if (_source != null) {
        await toggle();
      } else {
        await _open(AudioTrack.fromResource(resource));
      }
      return;
    }
    await _open(AudioTrack.fromResource(resource));
  }

  Future<void> toggle() async {
    final track = _track;
    if (track != null && _failed) {
      await _open(track);
      return;
    }
    final source = _source;
    if (source == null) {
      if (track != null) await _open(track);
      return;
    }
    try {
      final player = source.player;
      if (player.value.isPlaying) {
        await player.pause();
      } else {
        if (player.value.isCompleted) await player.seekTo(Duration.zero);
        await player.play();
      }
    } catch (_) {
      if (!_disposed) {
        _failed = true;
        notifyListeners();
      }
    }
  }

  Future<void> seek(Duration position) async {
    final source = _source;
    if (source == null) return;
    final duration = source.player.value.duration;
    var target = position.isNegative ? Duration.zero : position;
    if (duration > Duration.zero && target > duration) target = duration;
    try {
      await source.player.seekTo(target);
    } catch (_) {
      // Ignore seeking errors while the source is shutting down.
    }
  }

  Future<void> close() async {
    if (_disposed) return;
    _run++;
    final source = _source;
    _source = null;
    _track = null;
    _loading = false;
    _failed = false;
    notifyListeners();
    if (source != null) {
      source.player.removeListener(_onPlayerChanged);
      await _stopAndRelease(source);
    }
  }

  Future<void> _open(AudioTrack track) async {
    if (_disposed) return;
    final run = ++_run;
    final previous = _source;
    if (_visible.contains(track.mediaId)) {
      _queue = _visible;
      chatActions = _visibleActions;
    } else if (!_queue.contains(track.mediaId)) {
      chatActions = null;
    }
    _completed = false;
    _source = null;
    _track = track;
    _loading = true;
    _failed = false;
    notifyListeners();
    if (previous != null) {
      previous.player.removeListener(_onPlayerChanged);
      await _stopAndRelease(previous);
      if (run != _run || _disposed) return;
    }
    try {
      final bytes = await _client.download(
        track.mediaId,
        category: MediaCacheKinds.fromMetadata(
          kind: track.kind,
          mime: track.mime,
        ),
      );
      if (run != _run || _disposed) return;
      final cover = extractCoverArt(bytes);
      if (cover != null) covers[track.mediaId] = cover;
      tags[track.mediaId] = extractTags(bytes);
      final source = await preparePlayback(bytes, track.mime);
      if (run != _run || _disposed) {
        await _release(source);
        return;
      }
      _source = source;
      await source.player.initialize().timeout(const Duration(seconds: 12));
      if (!source.player.value.isInitialized) {
        throw StateError('The platform could not open this media');
      }
      if (run != _run || _disposed) {
        if (_source == source) _source = null;
        await _release(source);
        return;
      }
      durations[track.mediaId] = source.player.value.duration;
      await source.player.setLooping(_repeat == 2);
      source.player.addListener(_onPlayerChanged);
      await source.player.play();
      await source.player.setPlaybackSpeed(_speed);
      if (run != _run || _disposed) return;
      _loading = false;
      _failed = false;
      notifyListeners();
      if (track.isVoice && !listened.contains(track.mediaId)) {
        unawaited(_markListened(track.mediaId));
      }
    } catch (_) {
      if (run != _run || _disposed) return;
      final source = _source;
      _source = null;
      if (source != null) {
        source.player.removeListener(_onPlayerChanged);
        unawaited(_release(source));
      }
      _loading = false;
      _failed = true;
      notifyListeners();
    }
  }

  /// The server says this voice note has been played.
  void markHeard(String mediaId) {
    if (!_disposed && listened.add(mediaId)) notifyListeners();
  }

  Future<void> _markListened(String mediaId) async {
    try {
      if (await _client.markListened(mediaId) && !_disposed) {
        listened.add(mediaId);
        notifyListeners();
      }
    } catch (_) {
      // Offline: the next play tries again.
    }
  }

  void _onPlayerChanged() {
    if (_disposed) return;
    final player = _source?.player;
    if (player == null) return;
    if (!player.value.isCompleted) {
      _completed = false;
    } else if (!_completed && !_loading) {
      _completed = true;
      if (_repeat == 2) {
        // Only reached when the platform ignores looping.
        unawaited(_restart(player));
      } else {
        unawaited(skip(1, auto: true));
      }
    }
    if (player.value.hasError && !_failed) {
      _failed = true;
      notifyListeners();
    }
  }

  Future<void> _restart(VideoPlayerController player) async {
    try {
      // On completion video_player pauses and seeks to the end by itself.
      // Waiting for a pause of our own lets that finish first, so it cannot
      // cancel the replay.
      await player.pause();
      if (_disposed || _source?.player != player) return;
      await player.seekTo(Duration.zero);
      if (_disposed || _source?.player != player) return;
      await player.play();
    } catch (_) {
      // The source was closed while restarting.
    }
  }

  Future<void> _stopAndRelease(PlaybackSource source) async {
    try {
      await source.player.pause().timeout(const Duration(seconds: 2));
    } catch (_) {
      // The platform may fail before the player is ready.
    }
    await _release(source);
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
    _disposed = true;
    _run++;
    final source = _source;
    _source = null;
    _track = null;
    if (source != null) {
      source.player.removeListener(_onPlayerChanged);
      unawaited(_release(source));
    }
    super.dispose();
  }
}
