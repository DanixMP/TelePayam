import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:university_messenger/core/media/voice_message.dart';
import 'package:university_messenger/core/media/voice_recorder.dart';
import 'package:university_messenger/core/widgets/swm_icon.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';

const _cancelDistance = 110.0;
const _lockDistance = 70.0;

bool _isFa(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'fa';

void _notice(BuildContext context, String text) => ScaffoldMessenger.of(context)
    .showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
    );

/// The microphone button. Hold to record and release to send, slide towards
/// the text field to cancel, slide up to lock. With a mouse, one click starts
/// a locked recording.
class VoiceButton extends StatefulWidget {
  const VoiceButton({
    required this.recorder,
    required this.cancelDrag,
    required this.onStart,
    required this.onRecorded,
    super.key,
  });

  final VoiceRecorderController recorder;

  /// 0..1 progress of the slide-to-cancel gesture, shared with the strip.
  final ValueNotifier<double> cancelDrag;
  final VoidCallback onStart;
  final ValueChanged<VoiceRecording> onRecorded;

  @override
  State<VoiceButton> createState() => _VoiceButtonState();
}

class _VoiceButtonState extends State<VoiceButton> {
  Timer? _hold;
  int? _pointer;
  Offset _origin = Offset.zero;
  var _sendOnRelease = false;

  VoiceRecorderController get _recorder => widget.recorder;

  bool get _touch => switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => true,
    _ => false,
  };

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  Future<void> _start({required bool locked}) async {
    widget.cancelDrag.value = 0;
    widget.onStart();
    unawaited(HapticFeedback.mediumImpact());
    final fa = _isFa(context);
    var ok = false;
    try {
      ok = await _recorder.start(locked: locked);
    } catch (_) {
      if (mounted) {
        _notice(context, fa ? 'ضبط صدا ممکن نشد' : 'Could not start recording');
      }
      return;
    }
    if (!ok && mounted) {
      _notice(
        context,
        fa
            ? 'برای ضبط، دسترسی میکروفون را فعال کنید'
            : 'Allow microphone access to record',
      );
    }
  }

  Future<void> _send() async {
    final fa = _isFa(context);
    final onRecorded = widget.onRecorded;
    try {
      final recording = await _recorder.finish();
      if (recording != null) onRecorded(recording);
    } catch (_) {
      if (mounted) {
        _notice(context, fa ? 'ضبط صدا ناموفق بود' : 'Recording failed');
      }
    }
  }

  void _showHint() => _notice(
    context,
    _isFa(context)
        ? 'برای ضبط نگه دارید و برای ارسال رها کنید'
        : 'Hold to record, release to send',
  );

  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _origin = event.position;
    _sendOnRelease = _recorder.phase == VoicePhase.locked;
    if (_recorder.phase != VoicePhase.idle) return;
    if (!_touch) {
      unawaited(_start(locked: true));
    } else {
      _hold = Timer(
        const Duration(milliseconds: 180),
        () => unawaited(_start(locked: false)),
      );
    }
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer || _recorder.phase != VoicePhase.holding) {
      return;
    }
    final delta = event.position - _origin;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final towardsStart = rtl ? delta.dx : -delta.dx;
    widget.cancelDrag.value = (towardsStart / _cancelDistance).clamp(0.0, 1.0);
    if (towardsStart >= _cancelDistance) {
      unawaited(HapticFeedback.heavyImpact());
      unawaited(_recorder.cancel());
    } else if (-delta.dy >= _lockDistance) {
      unawaited(HapticFeedback.selectionClick());
      widget.cancelDrag.value = 0;
      _recorder.lock();
    }
  }

  void _up(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    if (_hold?.isActive ?? false) {
      _hold!.cancel();
      _showHint();
    } else if (_recorder.phase == VoicePhase.starting && _touch) {
      // Released before the microphone was ready.
      unawaited(_recorder.cancel());
      _showHint();
    } else if (_recorder.phase == VoicePhase.holding) {
      unawaited(_send());
    } else if (_recorder.phase == VoicePhase.locked && _sendOnRelease) {
      unawaited(_send());
    }
    widget.cancelDrag.value = 0;
  }

  void _cancelled(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _hold?.cancel();
    widget.cancelDrag.value = 0;
    // The system took the finger away: keep what was said.
    if (_recorder.phase == VoicePhase.holding) {
      _recorder.lock();
    } else if (_recorder.phase == VoicePhase.starting) {
      unawaited(_recorder.cancel());
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fa = _isFa(context);
    final holding = _recorder.phase == VoicePhase.holding;
    final locked = _recorder.phase == VoicePhase.locked;
    final label = locked
        ? (fa ? 'ارسال پیام صوتی' : 'Send voice message')
        : (fa ? 'ضبط پیام صوتی' : 'Record voice message');
    return Semantics(
      button: true,
      label: label,
      onTap: () => unawaited(locked ? _send() : _start(locked: true)),
      child: Listener(
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _cancelled,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: SizedBox.square(
            dimension: 48,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Halo that follows the loudness of the voice.
                if (holding || locked)
                  AnimatedScale(
                    scale: 1.25 + _recorder.level * 0.6,
                    duration: const Duration(milliseconds: 100),
                    child: _circle(scheme.primary.withValues(alpha: 0.25)),
                  ),
                AnimatedScale(
                  scale: holding ? 1.25 : 1,
                  duration: const Duration(milliseconds: 150),
                  child: _circle(
                    holding || locked ? scheme.primary : Colors.transparent,
                  ),
                ),
                if (locked)
                  SwmIcon(
                    'send-1',
                    size: AppIconSize.lg,
                    color: scheme.onPrimary,
                  )
                else
                  Icon(
                    Icons.mic_none_rounded,
                    size: 26,
                    color: holding ? scheme.onPrimary : scheme.onSurfaceVariant,
                  ),
                if (holding)
                  Positioned(
                    bottom: 76,
                    child: Container(
                      width: 36,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                          Icon(
                            Icons.keyboard_arrow_up_rounded,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _circle(Color color) => DecoratedBox(
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: const SizedBox.square(dimension: 48),
  );
}

/// Covers the text field while recording: timer plus either the
/// slide-to-cancel hint or, once locked, delete, waveform and pause.
class VoiceRecordStrip extends StatelessWidget {
  const VoiceRecordStrip({
    required this.recorder,
    required this.cancelDrag,
    super.key,
  });

  final VoiceRecorderController recorder;
  final ValueNotifier<double> cancelDrag;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fa = _isFa(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final locked = recorder.phase == VoicePhase.locked;
    final elapsed = recorder.elapsed;
    final blink = recorder.isPaused || elapsed.inMilliseconds % 1000 < 500;
    return Row(
      children: [
        if (locked)
          IconButton(
            tooltip: fa ? 'حذف' : 'Delete',
            icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
            onPressed: () => unawaited(recorder.cancel()),
          )
        else
          const SizedBox(width: 16),
        Icon(
          Icons.circle,
          size: 10,
          color: scheme.error.withValues(alpha: blink ? 1 : 0.2),
        ),
        const SizedBox(width: 8),
        Text(
          formatVoiceTime(elapsed),
          textDirection: TextDirection.ltr,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: locked
              ? Directionality(
                  textDirection: TextDirection.ltr,
                  child: CustomPaint(
                    size: const Size(double.infinity, 28),
                    painter: WaveformPainter(
                      values: recorder.recentLevels(60),
                      color: scheme.primary,
                      playedColor: scheme.primary,
                    ),
                  ),
                )
              : ValueListenableBuilder<double>(
                  valueListenable: cancelDrag,
                  builder: (context, drag, child) => Opacity(
                    opacity: 1 - drag,
                    child: Transform.translate(
                      offset: Offset((rtl ? 1 : -1) * drag * 60, 0),
                      child: child,
                    ),
                  ),
                  child: Text(
                    fa
                        ? (rtl ? 'برای لغو بکشید ›' : '‹ برای لغو بکشید')
                        : '‹ Slide to cancel',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
        ),
        if (locked)
          IconButton(
            tooltip: recorder.isPaused
                ? (fa ? 'ادامه' : 'Resume')
                : (fa ? 'مکث' : 'Pause'),
            icon: Icon(
              recorder.isPaused ? Icons.mic_rounded : Icons.pause_rounded,
              color: scheme.primary,
            ),
            onPressed: () => unawaited(
              recorder.isPaused ? recorder.resume() : recorder.pause(),
            ),
          )
        else
          const SizedBox(width: 24),
      ],
    );
  }
}
