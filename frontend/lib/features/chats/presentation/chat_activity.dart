import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:university_messenger/app/providers.dart';

/// Telegram-style "who is typing / recording" line. Shows [idle] when nobody is.
class ChatActivityText extends ConsumerWidget {
  const ChatActivityText({
    required this.conversationId,
    required this.isGroup,
    required this.idle,
    this.style,
    this.memberNames = const {},
    this.center = false,
    super.key,
  });

  final String conversationId;

  /// Groups name the people; a private chat only says what the peer does.
  final bool isGroup;
  final Widget idle;
  final TextStyle? style;

  /// Fallback for servers or events that carry no name.
  final Map<String, String> memberNames;
  final bool center;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typing =
        ref.watch(typingUsersProvider(conversationId)).valueOrNull ??
        const <String>{};
    final recording =
        ref.watch(recordingUsersProvider(conversationId)).valueOrNull ??
        const <String>{};
    if (typing.isEmpty && recording.isEmpty) return idle;

    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final repository = ref.read(chatRepositoryProvider);
    final format = MaterialLocalizations.of(context).formatDecimal;
    String name(String id) {
      final value =
          repository.activityName(id) ??
          memberNames[id] ??
          (fa ? 'کاربر' : 'Someone');
      return '\u2068$value\u2069';
    }

    String phrase(Set<String> ids, {required bool voice}) {
      final action = fa
          ? (voice ? 'در حال ضبط صدا' : 'در حال نوشتن')
          : (voice ? 'recording voice' : 'typing');
      // No trailing "…": the animated dots already say it is ongoing.
      if (!isGroup) return fa ? action : (voice ? 'Recording voice' : 'Typing');
      final first = name(ids.first);
      final who = switch (ids.length) {
        1 => first,
        2 => '$first ${fa ? 'و' : 'and'} ${name(ids.elementAt(1))}',
        _ =>
          fa
              ? '$first و ${format(ids.length - 1)} نفر دیگر'
              : '$first and ${format(ids.length - 1)} others',
      };
      if (fa) return '$who $action';
      return '$who ${ids.length == 1 ? 'is' : 'are'} $action';
    }

    final color = Theme.of(context).colorScheme.primary;
    final label = [
      if (recording.isNotEmpty) phrase(recording, voice: true),
      if (typing.isNotEmpty) phrase(typing, voice: false),
    ].join(fa ? '، ' : ', ');
    return Semantics(
      liveRegion: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: center
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        children: [
          _ActivityDots(color: color, recording: recording.isNotEmpty),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (style ?? const TextStyle()).copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bouncing dots while typing, a pulsing dot while recording.
class _ActivityDots extends StatefulWidget {
  const _ActivityDots({required this.color, required this.recording});

  final Color color;
  final bool recording;

  @override
  State<_ActivityDots> createState() => _ActivityDotsState();
}

class _ActivityDotsState extends State<_ActivityDots>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final count = widget.recording ? 1 : 3;
        return Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.ltr,
          children: [
            for (var i = 0; i < count; i++)
              Container(
                width: widget.recording ? 7 : 4,
                height: widget.recording ? 7 : 4,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(
                    alpha:
                        0.35 +
                        0.65 *
                            math
                                .sin((_controller.value - i * 0.2) * math.pi)
                                .abs(),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
