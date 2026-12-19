import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:university_messenger/features/calls/data/call_media_adapter.dart';

class LiveKitCallMediaAdapter extends CallMediaAdapter {
  Room? _room;
  Future<void>? _disconnecting;
  int _roomRevision = 0;
  bool _ready = false;
  bool _disposed = false;
  CallMediaConnection _connection = CallMediaConnection.disconnected;
  bool _microphoneEnabled = true;
  bool _cameraEnabled = false;
  bool _speakerEnabled = false;
  bool _usingFrontCamera = true;

  @override
  CallMediaConnection get connection => _connection;

  @override
  bool get microphoneEnabled => _microphoneEnabled;

  @override
  bool get cameraEnabled => _cameraEnabled;

  @override
  bool get speakerEnabled => _speakerEnabled;

  @override
  bool get canSwitchSpeaker => AudioManager.instance.canSwitchSpeakerphone;

  @override
  bool get hasRemoteVideo => _videoTrack(local: false) != null;

  @override
  bool get hasLocalVideo => _videoTrack(local: true) != null;

  @override
  Future<void> connect({
    required String url,
    required String token,
    required bool video,
  }) async {
    final cleanup = disconnect();
    final revision = _roomRevision;
    await cleanup;
    if (_disposed || revision != _roomRevision) return;
    final room = Room(
      roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
    );
    _room = room;
    room.addListener(_syncRoomState);
    _setConnection(CallMediaConnection.connecting);
    try {
      await room.prepareConnection(url, token);
      if (_room != room) return;
      await room.connect(url, token);
      if (_room != room) return;
      final participant = room.localParticipant;
      if (participant == null) {
        throw StateError('LiveKit connected without a local participant');
      }
      await participant.setMicrophoneEnabled(true);
      if (_room != room) return;
      if (video) {
        await participant.setCameraEnabled(true);
        if (_room != room) return;
      }
      if (canSwitchSpeaker) {
        await AudioManager.instance.setSpeakerOutputPreferred(video);
        if (_room != room) return;
      }
      _microphoneEnabled = true;
      _cameraEnabled = video;
      _speakerEnabled = video && canSwitchSpeaker;
      _usingFrontCamera = true;
      _ready = true;
      _syncRoomState();
    } catch (_) {
      if (_room != room) return;
      await disconnect();
      if (revision + 1 == _roomRevision) {
        _setConnection(CallMediaConnection.failed);
      }
      rethrow;
    }
  }

  @override
  Future<void> disconnect() {
    _roomRevision++;
    final room = _room;
    if (room == null) return _disconnecting ?? Future<void>.value();
    _room = null;
    _ready = false;
    room.removeListener(_syncRoomState);
    final cleanup = _disconnectRoom(room)
        .whenComplete(() => _disconnecting = null);
    _disconnecting = cleanup;
    _cameraEnabled = false;
    _microphoneEnabled = true;
    _speakerEnabled = false;
    _setConnection(CallMediaConnection.disconnected);
    return cleanup;
  }

  Future<void> _disconnectRoom(Room room) async {
    try {
      await room.disconnect();
    } finally {
      await room.dispose();
    }
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    final participant = _room?.localParticipant;
    if (participant == null) return;
    await participant.setMicrophoneEnabled(enabled);
    if (_room?.localParticipant != participant) return;
    _microphoneEnabled = enabled;
    notifyListeners();
  }

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    final participant = _room?.localParticipant;
    if (participant == null) return;
    await participant.setCameraEnabled(enabled);
    if (_room?.localParticipant != participant) return;
    _cameraEnabled = enabled;
    notifyListeners();
  }

  @override
  Future<void> setSpeakerEnabled(bool enabled) async {
    final room = _room;
    if (room == null || !canSwitchSpeaker) return;
    await AudioManager.instance.setSpeakerOutputPreferred(enabled);
    if (_room != room) return;
    _speakerEnabled = enabled;
    notifyListeners();
  }

  @override
  Future<void> switchCamera() async {
    final track = _videoTrack(local: true);
    if (track is! LocalVideoTrack) return;
    final useFrontCamera = !_usingFrontCamera;
    await track.setCameraPosition(
      useFrontCamera ? CameraPosition.front : CameraPosition.back,
    );
    if (_videoTrack(local: true) != track) return;
    _usingFrontCamera = useFrontCamera;
    notifyListeners();
  }

  @override
  Widget buildVideoView({required bool local, required Widget placeholder}) {
    final track = _videoTrack(local: local);
    return track == null
        ? placeholder
        : VideoTrackRenderer(track, fit: VideoViewFit.cover);
  }

  VideoTrack? _videoTrack({required bool local}) {
    final room = _room;
    if (room == null) return null;
    Participant? participant;
    if (local) {
      participant = room.localParticipant;
    } else {
      for (final remote in room.remoteParticipants.values) {
        participant = remote;
        break;
      }
    }
    if (participant == null) return null;
    for (final publication in participant.videoTrackPublications) {
      final track = publication.track;
      if (!publication.muted && track is VideoTrack) return track;
    }
    return null;
  }

  void _syncRoomState() {
    if (!_ready || _disposed) return;
    final state = _room?.connectionState.name;
    _connection = switch (state) {
      'connecting' => CallMediaConnection.connecting,
      'connected' => CallMediaConnection.connected,
      'reconnecting' => CallMediaConnection.reconnecting,
      'disconnected' => CallMediaConnection.disconnected,
      _ => _connection,
    };
    notifyListeners();
  }

  void _setConnection(CallMediaConnection value) {
    if (_connection == value) return;
    _connection = value;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(
      disconnect().catchError((Object error) {
        debugPrint('Call media cleanup failed: $error');
      }),
    );
    super.dispose();
  }
}
