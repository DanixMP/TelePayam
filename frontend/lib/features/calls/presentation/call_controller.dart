import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:university_messenger/core/network/api_exception.dart';
import 'package:university_messenger/core/network/realtime_client.dart';
import 'package:university_messenger/features/calls/data/call_api.dart';
import 'package:university_messenger/features/calls/data/call_media_adapter.dart';
import 'package:university_messenger/features/calls/data/call_realtime_gateway.dart';
import 'package:university_messenger/features/calls/domain/call_models.dart';

enum CallOperation {
  idle,
  loadingHistory,
  starting,
  accepting,
  declining,
  ending,
}

class CallFailure {
  const CallFailure(this.code, this.detail);

  final String code;
  final String detail;
}

class CallControllerState {
  const CallControllerState({
    this.history = const [],
    this.operation = CallOperation.idle,
    this.elapsed = Duration.zero,
    this.historyLoaded = false,
    this.currentCall,
    this.incomingCall,
    this.failure,
  });

  final List<CallSession> history;
  final CallOperation operation;
  final Duration elapsed;
  final bool historyLoaded;
  final CallSession? currentCall;
  final CallSession? incomingCall;
  final CallFailure? failure;

  bool get isBusy => operation != CallOperation.idle;

  CallControllerState copyWith({
    List<CallSession>? history,
    CallOperation? operation,
    Duration? elapsed,
    bool? historyLoaded,
    CallSession? currentCall,
    bool clearCurrentCall = false,
    CallSession? incomingCall,
    bool clearIncomingCall = false,
    CallFailure? failure,
    bool clearFailure = false,
  }) => CallControllerState(
    history: history ?? this.history,
    operation: operation ?? this.operation,
    elapsed: elapsed ?? this.elapsed,
    historyLoaded: historyLoaded ?? this.historyLoaded,
    currentCall: clearCurrentCall ? null : currentCall ?? this.currentCall,
    incomingCall: clearIncomingCall ? null : incomingCall ?? this.incomingCall,
    failure: clearFailure ? null : failure ?? this.failure,
  );
}

class CallController extends ChangeNotifier {
  CallController({
    required CallGateway api,
    required CallRealtimeGateway realtime,
    required CallMediaAdapter media,
    required String? Function() accountId,
    Random? random,
  }) : _api = api,
       _realtime = realtime,
       _media = media,
       _accountId = accountId,
       _random = random ?? Random.secure() {
    _media.addListener(_handleMediaChanged);
  }

  final CallGateway _api;
  final CallRealtimeGateway _realtime;
  final CallMediaAdapter _media;
  final String? Function() _accountId;
  final Random _random;
  StreamSubscription<RealtimeEvent>? _realtimeSubscription;
  Timer? _durationTimer;
  Timer? _ringingPollTimer;
  String? _joiningCallId;
  String? _joinedCallId;
  String? _leftCallId;
  bool _mediaActionInFlight = false;
  bool _historyRefreshInFlight = false;
  bool _ringingPollInFlight = false;
  bool _initialized = false;
  bool _disposed = false;
  CallControllerState _state = const CallControllerState();

  CallControllerState get state => _state;
  CallMediaAdapter get media => _media;
  bool get hasLeftCurrentCall =>
      _leftCallId != null && _state.currentCall?.id == _leftCallId;
  bool get canControlMedia =>
      !_mediaActionInFlight &&
      !hasLeftCurrentCall &&
      _state.currentCall?.status == CallStatus.active &&
      _joinedCallId == _state.currentCall?.id &&
      _media.connection == CallMediaConnection.connected;

  Future<void> initialize({
    bool loadHistory = true,
    bool connectRealtime = true,
  }) async {
    if (_initialized || _disposed) return;
    _initialized = true;
    _realtimeSubscription = _realtime.events.listen(_handleRealtimeEvent);
    if (connectRealtime) await _realtime.connect();
    if (loadHistory) await refreshHistory();
  }

  Future<void> refreshHistory() async {
    if (_disposed || _historyRefreshInFlight || _state.isBusy) return;
    _historyRefreshInFlight = true;
    final historyAtStart = _state.history.toSet();
    _setState(
      _state.copyWith(
        operation: CallOperation.loadingHistory,
        clearFailure: !hasLeftCurrentCall,
      ),
    );
    try {
      final snapshots = {
        for (final call in await _api.history()) call.id: call,
      };
      if (_disposed || _state.operation != CallOperation.loadingHistory) return;
      for (final known in _state.history) {
        final snapshot = snapshots[known.id];
        if (_isStaleCallUpdate(known, snapshot) ||
            (snapshot == null && !historyAtStart.contains(known))) {
          snapshots[known.id] = known;
        }
      }
      // Reconcile calls already on screen if an event was missed while offline.
      for (final call in [_state.currentCall, _state.incomingCall]) {
        final latest = snapshots[call?.id];
        if (latest != null && latest.status != call?.status) {
          _applyCall(latest);
        }
      }
      final calls = snapshots.values.toList();
      calls.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      CallSession? incoming = _state.incomingCall;
      CallSession? current = _state.currentCall;
      for (final call in calls) {
        if (call.status == CallStatus.ringing) {
          if (_isIncomingInvitation(call) && incoming == null) {
            incoming = call;
          } else if (call.callerId == _accountId() && current == null) {
            current = call;
          }
        } else if (call.status == CallStatus.active && current == null) {
          current = call;
        }
      }
      _setState(
        _state.copyWith(
          history: calls,
          historyLoaded: true,
          operation: CallOperation.idle,
          currentCall: current,
          clearCurrentCall: current == null,
          incomingCall: incoming,
          clearIncomingCall: incoming == null,
        ),
      );
      if (current?.status == CallStatus.active) {
        unawaited(_join(current!));
      } else if (current?.status == CallStatus.ringing) {
        _startRingingPoll(current!);
      }
    } catch (error) {
      if (_state.operation == CallOperation.loadingHistory) {
        if (hasLeftCurrentCall) {
          _setState(_state.copyWith(operation: CallOperation.idle));
        } else {
          _recordFailure(error, operation: CallOperation.idle);
        }
      }
    } finally {
      _historyRefreshInFlight = false;
    }
  }

  Future<bool> startOutgoing({
    required String conversationId,
    required CallKind kind,
  }) async {
    if (_state.isBusy) return false;
    final current = _state.currentCall;
    if (current?.isOngoing == true) {
      _setState(
        _state.copyWith(
          failure: const CallFailure(
            'call_in_progress',
            'A call is already in progress',
          ),
        ),
      );
      return false;
    }
    _setState(
      _state.copyWith(operation: CallOperation.starting, clearFailure: true),
    );
    try {
      final call = await _api.createCall(
        conversationId: conversationId,
        clientCallId: _newClientCallId(),
        kind: kind,
      );
      _applyCall(call, completedOperation: CallOperation.starting);
      return true;
    } catch (error) {
      if (_state.operation == CallOperation.starting) {
        _recordFailure(error, operation: CallOperation.idle);
      }
      return false;
    }
  }

  Future<bool> acceptIncoming([String? callId]) async {
    final call = _findCall(callId) ?? _state.incomingCall;
    if (call == null || _state.isBusy) return false;
    _setState(
      _state.copyWith(operation: CallOperation.accepting, clearFailure: true),
    );
    try {
      final accepted = await _api.accept(call.id);
      _applyCall(accepted, completedOperation: CallOperation.accepting);
      await _join(accepted);
      return true;
    } catch (error) {
      if (_state.operation == CallOperation.accepting) {
        _recordFailure(error, operation: CallOperation.idle);
      }
      return false;
    }
  }

  Future<bool> declineIncoming([String? callId]) async {
    final call = _findCall(callId) ?? _state.incomingCall;
    if (call == null || _state.isBusy) return false;
    _setState(
      _state.copyWith(operation: CallOperation.declining, clearFailure: true),
    );
    try {
      final declined = await _api.decline(call.id);
      _applyCall(declined, completedOperation: CallOperation.declining);
      return true;
    } catch (error) {
      if (_state.operation == CallOperation.declining) {
        _recordFailure(error, operation: CallOperation.idle);
      }
      return false;
    }
  }

  Future<bool> endCurrent() async {
    final call = _state.currentCall;
    if (call == null ||
        !call.isOngoing ||
        _state.operation == CallOperation.ending) {
      return false;
    }
    _leftCallId = call.id;
    _stopDuration();
    _setState(
      _state.copyWith(operation: CallOperation.ending, clearFailure: true),
    );
    _disconnectCallMedia(call.id);
    try {
      final ended = await _api.end(call.id);
      _applyCall(ended, completedOperation: CallOperation.ending);
      return true;
    } catch (error) {
      final ended = _findCall(call.id)?.isOngoing == false;
      _setState(
        _state.copyWith(
          operation: CallOperation.idle,
          clearFailure: ended,
          failure: ended
              ? null
              : CallFailure('call_end_failed', error.toString()),
        ),
      );
      return ended;
    }
  }

  Future<void> setMicrophoneEnabled(bool enabled) =>
      _runMediaAction(() => _media.setMicrophoneEnabled(enabled));

  Future<void> setCameraEnabled(bool enabled) =>
      _runMediaAction(() => _media.setCameraEnabled(enabled));

  Future<void> setSpeakerEnabled(bool enabled) =>
      _runMediaAction(() => _media.setSpeakerEnabled(enabled));

  Future<void> switchCamera() => _runMediaAction(_media.switchCamera);

  Future<void> retryMediaConnection() async {
    final call = _state.currentCall;
    if (call == null || !_canJoin(call) || _joiningCallId != null) return;
    _joinedCallId = null;
    clearFailure();
    await _join(call);
  }

  void clearFailure() => _setState(_state.copyWith(clearFailure: true));

  void dismissFinishedCall() {
    final call = _state.currentCall;
    if (call == null || call.isOngoing) {
      return;
    }
    _setState(
      _state.copyWith(
        clearCurrentCall: true,
        elapsed: Duration.zero,
        clearFailure: true,
      ),
    );
  }

  void _handleRealtimeEvent(RealtimeEvent event) {
    if (event.type == 'connected') {
      if (_state.historyLoaded) unawaited(refreshHistory());
      return;
    }
    if (!const {
      'call.invite',
      'call.accept',
      'call.decline',
      'call.end',
      'call.state',
    }.contains(event.type)) {
      return;
    }
    final data = event.data;
    if (data is! Map) return;
    try {
      final call = CallSession.fromJson(Map<String, dynamic>.from(data));
      _applyCall(call);
      if (call.status == CallStatus.active) unawaited(_join(call));
    } catch (_) {
      // Malformed call events are ignored; REST history repairs state on reconnect.
    }
  }

  void _applyCall(CallSession call, {CallOperation? completedOperation}) {
    if (_disposed) return;
    final clearOperation = _state.operation == completedOperation;
    if (_isStaleCallUpdate(_findCall(call.id), call)) {
      if (clearOperation) {
        _setState(_state.copyWith(operation: CallOperation.idle));
      }
      return;
    }
    final history = [..._state.history];
    history.removeWhere((item) => item.id == call.id);
    history.add(call);
    history.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final previous = _state.currentCall;
    var current = previous;
    CallSession? incoming = _state.incomingCall;
    if (call.status == CallStatus.ringing) {
      if (_isIncomingInvitation(call)) {
        incoming = call;
      } else if (call.callerId == _accountId() &&
          (previous?.isOngoing != true || previous?.id == call.id)) {
        current = call;
      }
    } else if (call.status == CallStatus.active) {
      if (previous != null && previous.id != call.id) {
        _disconnectCallMedia(previous.id);
      }
      current = call;
      if (incoming?.id == call.id) incoming = null;
    } else {
      if (current?.id == call.id ||
          (current == null && completedOperation == CallOperation.starting)) {
        current = call;
      }
      if (incoming?.id == call.id) incoming = null;
      if (_leftCallId == call.id) _leftCallId = null;
    }
    _setState(
      _state.copyWith(
        history: history,
        historyLoaded: true,
        operation: clearOperation ? CallOperation.idle : null,
        currentCall: current,
        clearCurrentCall: current == null,
        incomingCall: incoming,
        clearIncomingCall: incoming == null,
        clearFailure:
            clearOperation || (!call.isOngoing && current?.id == call.id),
      ),
    );
    if (current?.id != call.id) return;
    if (call.status == CallStatus.ringing) {
      _startRingingPoll(call);
    } else {
      _stopRingingPoll();
      if (call.status == CallStatus.active) {
        if (!hasLeftCurrentCall &&
            (previous?.id != call.id || previous?.status != call.status)) {
          _startDuration(call);
        }
      } else {
        _stopDuration();
        _disconnectCallMedia(call.id);
      }
    }
  }

  bool _isStaleCallUpdate(CallSession? known, CallSession? update) {
    if (known == null || update == null || !update.isOngoing) return false;
    return !known.isOngoing ||
        (known.status == CallStatus.active &&
            update.status == CallStatus.ringing);
  }

  bool _canJoin(CallSession call) =>
      !_disposed &&
      _leftCallId != call.id &&
      _state.currentCall?.id == call.id &&
      _state.currentCall?.status == CallStatus.active;

  Future<void> _join(CallSession call) async {
    if (!_canJoin(call) ||
        _joinedCallId == call.id ||
        _joiningCallId == call.id) {
      return;
    }
    _joiningCallId = call.id;
    try {
      final token = await _api.tokenFor(call.id);
      if (!_canJoin(call)) return;
      await _media.connect(
        url: token.url,
        token: token.token,
        video: call.kind == CallKind.video,
      );
      if (!_canJoin(call)) return;
      _joinedCallId = call.id;
      _startDuration(call);
    } catch (error) {
      if (_canJoin(call)) {
        _recordFailure(error, fallbackCode: 'media_connection_failed');
      }
    } finally {
      if (_joiningCallId == call.id) _joiningCallId = null;
    }
  }

  void _disconnectCallMedia(String callId) {
    if (_joinedCallId != callId && _joiningCallId != callId) return;
    _joinedCallId = null;
    _joiningCallId = null;
    unawaited(_disconnectMedia());
  }

  Future<void> _disconnectMedia() async {
    try {
      await _media.disconnect();
    } catch (error) {
      debugPrint('Call media cleanup failed: $error');
    }
  }

  Future<void> _runMediaAction(Future<void> Function() action) async {
    if (!canControlMedia) return;
    final call = _state.currentCall!;
    _mediaActionInFlight = true;
    notifyListeners();
    try {
      await action();
      if (_canJoin(call)) clearFailure();
    } catch (error) {
      if (_canJoin(call)) {
        _recordFailure(error, fallbackCode: 'media_device_error');
      }
    } finally {
      _mediaActionInFlight = false;
      if (!_disposed) notifyListeners();
    }
  }

  bool _isIncomingInvitation(CallSession call) =>
      call.isIncomingFor(_accountId()) &&
      call.participantFor(_accountId())?.status ==
          CallParticipantStatus.invited;

  CallSession? _findCall(String? id) {
    if (id == null) return null;
    if (_state.currentCall?.id == id) return _state.currentCall;
    if (_state.incomingCall?.id == id) return _state.incomingCall;
    for (final call in _state.history) {
      if (call.id == id) return call;
    }
    return null;
  }

  String _newClientCallId() {
    final random = List.generate(
      12,
      (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return '${DateTime.now().microsecondsSinceEpoch}-$random';
  }

  void _startDuration(CallSession call) {
    _durationTimer?.cancel();
    void update() {
      final startedAt = call.startedAt;
      final elapsed = startedAt == null
          ? Duration.zero
          : DateTime.now().toUtc().difference(startedAt.toUtc());
      _setState(
        _state.copyWith(elapsed: elapsed.isNegative ? Duration.zero : elapsed),
      );
    }

    update();
    _durationTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => update(),
    );
  }

  void _stopDuration() {
    _durationTimer?.cancel();
    _durationTimer = null;
  }

  void _startRingingPoll(CallSession call) {
    if (_disposed) return;
    if (_ringingPollTimer?.isActive == true) return;
    _ringingPollTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (_ringingPollInFlight || _state.currentCall?.id != call.id) return;
      _ringingPollInFlight = true;
      try {
        final latest = await _api.getCall(call.id);
        if (_state.currentCall?.id != call.id) return;
        _applyCall(latest);
        if (latest.status == CallStatus.active) unawaited(_join(latest));
      } catch (_) {
        // Websocket reconnect and the next poll remain available for recovery.
      } finally {
        _ringingPollInFlight = false;
      }
    });
  }

  void _stopRingingPoll() {
    _ringingPollTimer?.cancel();
    _ringingPollTimer = null;
    _ringingPollInFlight = false;
  }

  void _handleMediaChanged() {
    if (_disposed) return;
    final call = _state.currentCall;
    if (call?.status == CallStatus.active &&
        _joinedCallId == call?.id &&
        _media.connection == CallMediaConnection.disconnected) {
      _joinedCallId = null;
      _setState(
        _state.copyWith(
          failure: const CallFailure(
            'media_connection_failed',
            'The media room disconnected',
          ),
        ),
      );
      return;
    }
    notifyListeners();
  }

  void _recordFailure(
    Object error, {
    CallOperation? operation,
    String fallbackCode = 'request_failed',
  }) {
    final failure = error is ApiException
        ? CallFailure(error.code, error.detail)
        : CallFailure(fallbackCode, error.toString());
    _setState(_state.copyWith(operation: operation, failure: failure));
  }

  void _setState(CallControllerState value) {
    if (_disposed) return;
    _state = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopDuration();
    _stopRingingPoll();
    _media.removeListener(_handleMediaChanged);
    unawaited(_realtimeSubscription?.cancel());
    unawaited(_disconnectMedia());
    super.dispose();
  }
}
