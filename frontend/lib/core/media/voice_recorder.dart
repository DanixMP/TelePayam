import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:university_messenger/core/media/voice_file_native.dart'
    if (dart.library.js_interop) 'package:university_messenger/core/media/voice_file_web.dart';

/// A finished recording, ready to upload.
class VoiceRecording {
  const VoiceRecording({
    required this.bytes,
    required this.mime,
    required this.duration,
    required this.waveform,
  });

  final Uint8List bytes;
  final String mime;
  final double duration;

  /// Loudness bars, each 0..31.
  final List<int> waveform;
}

enum VoicePhase { idle, starting, holding, locked }

class VoiceRecorderController extends ChangeNotifier {
  // Browsers upload WAV (32 KB per second), which must fit in 25 MB.
  static const maxDuration = Duration(minutes: kIsWeb ? 13 : 30);
  static const _webSampleRate = 16000;
  static const _minDuration = Duration(milliseconds: 800);

  AudioRecorder? _recorder;
  StreamSubscription<Amplitude>? _amplitude;
  final _clock = Stopwatch();
  final _levels = <double>[];
  Future<void> _queue = Future.value();
  var _run = 0;
  var _disposed = false;

  var _phase = VoicePhase.idle;
  var _paused = false;

  VoicePhase get phase => _phase;
  bool get isRecording =>
      _phase == VoicePhase.holding || _phase == VoicePhase.locked;
  bool get isPaused => _paused;
  Duration get elapsed => _clock.elapsed;
  double get level => _paused || _levels.isEmpty ? 0 : _levels.last;

  /// The most recent samples, for the live waveform.
  List<double> recentLevels(int count) =>
      _levels.sublist(max(0, _levels.length - count));

  /// Recorder calls must not overlap: a release can arrive mid-start.
  Future<T> _serial<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Returns false when the microphone may not be used.
  Future<bool> start({required bool locked}) async {
    if (_phase != VoicePhase.idle) return true;
    final run = ++_run;
    _phase = VoicePhase.starting;
    _notify();
    try {
      return await _serial(() async {
        if (run != _run) return true;
        final recorder = _recorder ??= AudioRecorder();
        if (!await recorder.hasPermission()) {
          if (run == _run) _reset();
          return false;
        }
        if (run != _run) return true;
        // Browser-compressed recordings (MediaRecorder) carry no duration and
        // do not play reliably in other browsers, so the web records WAV.
        final aac =
            !kIsWeb && await recorder.isEncoderSupported(AudioEncoder.aacLc);
        final encoder = kIsWeb
            ? AudioEncoder.wav
            : (aac ? AudioEncoder.aacLc : AudioEncoder.opus);
        await recorder.start(
          RecordConfig(
            encoder: encoder,
            bitRate: 48000,
            sampleRate: aac ? 44100 : 48000,
            numChannels: 1,
            autoGain: true,
            noiseSuppress: true,
            echoCancel: true,
          ),
          path: await newVoiceFilePath(aac ? 'm4a' : 'ogg'),
        );
        if (run != _run) {
          await recorder.cancel();
          return true;
        }
        _levels.clear();
        _clock
          ..reset()
          ..start();
        _phase = locked ? VoicePhase.locked : VoicePhase.holding;
        _amplitude = recorder
            .onAmplitudeChanged(const Duration(milliseconds: 80))
            .listen(_onAmplitude);
        _notify();
        return true;
      });
    } catch (_) {
      if (run == _run) _reset();
      rethrow;
    }
  }

  void _onAmplitude(Amplitude value) {
    if (_paused || !isRecording) return;
    // dBFS: treat -50 dB and below as silence.
    final level = (value.current + 50) / 50;
    _levels.add(level.isFinite ? level.clamp(0.0, 1.0) : 0.0);
    if (_clock.elapsed >= maxDuration) {
      // Stop growing, but let the person decide whether to send.
      _phase = VoicePhase.locked;
      unawaited(pause());
    }
    _notify();
  }

  void lock() {
    if (_phase != VoicePhase.holding) return;
    _phase = VoicePhase.locked;
    _notify();
  }

  Future<void> pause() async {
    if (!isRecording || _paused) return;
    _paused = true;
    _clock.stop();
    _notify();
    await _serial(() async => _recorder?.pause());
  }

  Future<void> resume() async {
    if (!isRecording || !_paused || _clock.elapsed >= maxDuration) return;
    await _serial(() async => _recorder?.resume());
    if (!isRecording) return;
    _paused = false;
    _clock.start();
    _notify();
  }

  void _reset() {
    _run++;
    unawaited(_amplitude?.cancel());
    _amplitude = null;
    _clock.stop();
    _paused = false;
    _phase = VoicePhase.idle;
    _notify();
  }

  Future<void> cancel() async {
    if (_phase == VoicePhase.idle) return;
    final started = isRecording;
    _reset();
    if (started) await _serial(() async => _recorder?.cancel());
  }

  /// Stops and returns the recording, or null if it was too short to send.
  Future<VoiceRecording?> finish() async {
    if (!isRecording) {
      await cancel();
      return null;
    }
    final length = _clock.elapsed;
    if (length < _minDuration) {
      await cancel();
      return null;
    }
    final waveform = buildWaveform(_levels);
    _reset();
    return _serial(() async {
      final path = await _recorder?.stop();
      if (path == null) throw StateError('Nothing was recorded');
      try {
        var bytes = await XFile(path).readAsBytes();
        if (kIsWeb) bytes = _shrinkWav(bytes, _webSampleRate);
        return VoiceRecording(
          bytes: bytes,
          mime: _sniffMime(bytes),
          duration: length.inMilliseconds / 1000,
          waveform: waveform,
        );
      } finally {
        await discardVoiceFile(path);
      }
    });
  }

  /// Downsamples to at most [bars] peaks and normalises them to 0..31.
  static List<int> buildWaveform(List<double> levels, {int bars = 64}) {
    if (levels.isEmpty) return const [];
    final count = min(bars, levels.length);
    final peaks = [
      for (var i = 0; i < count; i++)
        levels
            .sublist(
              i * levels.length ~/ count,
              (i + 1) * levels.length ~/ count,
            )
            .reduce(max),
    ];
    final top = peaks.reduce(max);
    return [
      for (final peak in peaks) top < 0.05 ? 0 : (peak / top * 31).round(),
    ];
  }

  /// Resamples 16-bit PCM WAV to mono [rate] Hz. Anything else is returned
  /// unchanged.
  static Uint8List _shrinkWav(Uint8List wav, int rate) {
    if (wav.length < 44 || String.fromCharCodes(wav, 0, 4) != 'RIFF') {
      return wav;
    }
    final input = ByteData.sublistView(wav);
    var channels = 0;
    var sourceRate = 0;
    var bits = 0;
    var offset = 12;
    while (offset + 8 <= wav.length) {
      final id = String.fromCharCodes(wav, offset, offset + 4);
      var size = input.getUint32(offset + 4, Endian.little);
      final start = offset + 8;
      if (id == 'fmt ' && start + 16 <= wav.length) {
        channels = input.getUint16(start + 2, Endian.little);
        sourceRate = input.getUint32(start + 4, Endian.little);
        bits = input.getUint16(start + 14, Endian.little);
      } else if (id == 'data') {
        if (bits != 16 || channels < 1 || sourceRate <= rate) return wav;
        size = min(size, wav.length - start);
        final frame = channels * 2;
        final frames = size ~/ frame;
        final count = frames * rate ~/ sourceRate;
        final out = ByteData(44 + count * 2);
        void tag(int at, String text) {
          for (var i = 0; i < 4; i++) {
            out.setUint8(at + i, text.codeUnitAt(i));
          }
        }

        tag(0, 'RIFF');
        out.setUint32(4, 36 + count * 2, Endian.little);
        tag(8, 'WAVE');
        tag(12, 'fmt ');
        out.setUint32(16, 16, Endian.little);
        out.setUint16(20, 1, Endian.little); // PCM
        out.setUint16(22, 1, Endian.little); // mono
        out.setUint32(24, rate, Endian.little);
        out.setUint32(28, rate * 2, Endian.little);
        out.setUint16(32, 2, Endian.little);
        out.setUint16(34, 16, Endian.little);
        tag(36, 'data');
        out.setUint32(40, count * 2, Endian.little);
        // Averaging each window also filters out most aliasing.
        for (var i = 0; i < count; i++) {
          final from = i * frames ~/ count;
          final to = (i + 1) * frames ~/ count;
          var sum = 0;
          for (var f = from; f < to; f++) {
            sum += input.getInt16(start + f * frame, Endian.little);
          }
          out.setInt16(44 + i * 2, sum ~/ (to - from), Endian.little);
        }
        return out.buffer.asUint8List();
      }
      offset = start + size + (size & 1);
    }
    return wav;
  }

  static String _sniffMime(Uint8List bytes) {
    if (bytes.length >= 4) {
      if (String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF') {
        return 'audio/wav';
      }
      if (String.fromCharCodes(bytes.sublist(0, 4)) == 'OggS') {
        return 'audio/ogg';
      }
      if (bytes[0] == 0x1A && bytes[1] == 0x45) return 'audio/webm';
    }
    return 'audio/mp4';
  }

  @override
  void dispose() {
    _disposed = true;
    final started = isRecording;
    _reset();
    unawaited(
      _serial(() async {
        if (started) await _recorder?.cancel();
        await _recorder?.dispose();
      }),
    );
    super.dispose();
  }
}
