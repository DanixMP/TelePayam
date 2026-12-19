import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/l10n/jalali_dates.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

/// Groups bigger than this do not expose who has seen a message
/// (the backend enforces the same limit).
const messageReceiptsGroupLimit = 100;

/// Which kind of "seen" box the message menu shows on top.
enum ReceiptsMode {
  /// No box (channels, big groups, other people's messages in a private chat).
  none,

  /// Private chat: a small box with the time the peer saw the message.
  direct,

  /// Group: a box that opens the list of people who saw the message.
  group,
}

class MessageReader {
  const MessageReader({
    required this.userId,
    required this.name,
    this.avatarId,
    this.readAt,
    this.emoji,
  });

  factory MessageReader.fromJson(Map<String, dynamic> json) {
    final user = Map<String, dynamic>.from(json['user'] as Map);
    final name = [
      user['first_name'],
      user['last_name'],
    ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
    return MessageReader(
      userId: user['id'].toString(),
      name: name.isNotEmpty ? name : (user['handle']?.toString() ?? ''),
      avatarId: user['avatar_id']?.toString(),
      readAt: _parseServerUtc(json['read_at']),
      emoji: json['emoji']?.toString(),
    );
  }

  final String userId;
  final String name;
  final String? avatarId;
  final DateTime? readAt;
  final String? emoji;
}

/// One person's reaction to a message, with the moment they chose it.
class MessageReactor {
  const MessageReactor({
    required this.userId,
    required this.name,
    required this.emoji,
    this.avatarId,
    this.reactedAt,
  });

  factory MessageReactor.fromJson(Map<String, dynamic> json) {
    final user = Map<String, dynamic>.from(json['user'] as Map);
    final name = [
      user['first_name'],
      user['last_name'],
    ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
    return MessageReactor(
      userId: user['id'].toString(),
      name: name.isNotEmpty ? name : (user['handle']?.toString() ?? ''),
      avatarId: user['avatar_id']?.toString(),
      emoji: json['emoji'].toString(),
      reactedAt: _parseServerUtc(json['reacted_at']),
    );
  }

  final String userId;
  final String name;
  final String emoji;
  final String? avatarId;
  final DateTime? reactedAt;
}

class MessageReceipts {
  const MessageReceipts({
    this.myReaction,
    this.available = true,
    this.readers = const [],
    this.reactionsAvailable = true,
    this.reactions = const [],
  });

  factory MessageReceipts.fromJson(
    Map<String, dynamic> json,
  ) => MessageReceipts(
    myReaction: json['my_reaction']?.toString(),
    available: json['available'] as bool? ?? true,
    readers: (json['readers'] as List? ?? const [])
        .map(
          (item) =>
              MessageReader.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
    reactionsAvailable: json['reactions_available'] as bool? ?? true,
    reactions: (json['reactions'] as List? ?? const [])
        .map(
          (item) =>
              MessageReactor.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
  );

  final String? myReaction;
  final bool available;
  final List<MessageReader> readers;
  final bool reactionsAvailable;
  final List<MessageReactor> reactions;
}

/// Loads the caller's own reaction and who has seen [messageId].
/// Never throws: a failure simply yields `null`.
Future<MessageReceipts?> fetchMessageReceipts(Dio dio, String messageId) async {
  try {
    final response = await dio.get<Map<String, dynamic>>(
      '/messages/$messageId/receipts',
    );
    return MessageReceipts.fromJson(response.data!);
  } catch (_) {
    return null;
  }
}

/// Iran has no daylight saving time since 2022: Tehran is always UTC+03:30.
const _tehranOffset = Duration(hours: 3, minutes: 30);

/// The server sends UTC. Some databases (SQLite) drop the zone marker, so a
/// value without one is still UTC — never the device's local time.
DateTime? _parseServerUtc(Object? raw) {
  final text = raw?.toString() ?? '';
  if (text.isEmpty) return null;
  final hasZone = RegExp(r'(Z|[+-]\d\d:?\d\d)$').hasMatch(text);
  return DateTime.tryParse(hasZone ? text : '${text}Z')?.toUtc();
}

/// Wall-clock time in Tehran (the returned value is flagged UTC only so that
/// its fields hold the Tehran hour/day; do not convert it again).
DateTime _tehranWallClock(DateTime time) => time.toUtc().add(_tehranOffset);

String _seenTime(BuildContext context, DateTime time) {
  final tehran = _tehranWallClock(time);
  final now = _tehranWallClock(DateTime.now());
  final material = MaterialLocalizations.of(context);
  final clock = material.formatTimeOfDay(
    TimeOfDay(hour: tehran.hour, minute: tehran.minute),
    alwaysUse24HourFormat: true,
  );
  if (DateUtils.isSameDay(tehran, now)) return clock;
  final day = DateUtils.isSameDay(tehran, now.subtract(const Duration(days: 1)))
      ? context.l10n.yesterday
      : context.l10n.jalaliDate(tehran);
  return '$day $clock';
}

Widget _personAvatar(String? avatarId, String name, double radius) =>
    ContactAvatar(
      id: avatarId,
      radius: radius,
      fallback: CircleAvatar(
        radius: radius,
        child: Text(
          name.isEmpty ? '?' : name.characters.first.toUpperCase(),
          style: TextStyle(fontSize: radius * 0.9),
        ),
      ),
    );

Widget _readerAvatar(MessageReader reader, double radius) =>
    _personAvatar(reader.avatarId, reader.name, radius);

/// The box on top of the message menu.
class ReceiptsHeader extends StatelessWidget {
  const ReceiptsHeader({
    required this.mode,
    required this.receipts,
    required this.loading,
    required this.onOpenReaders,
    super.key,
  });

  static const double height = 46;

  final ReceiptsMode mode;
  final MessageReceipts? receipts;
  final bool loading;
  final VoidCallback onOpenReaders;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final data = receipts;
    // Request failed: keep the row's space but show nothing misleading.
    if (data == null && !loading) return const SizedBox(height: height);
    final readers = data?.readers ?? const <MessageReader>[];
    final seen = readers.isNotEmpty;

    String label = '…';
    if (data != null) {
      if (!seen) {
        label = l10n.chatNotSeenYet;
      } else if (mode == ReceiptsMode.group) {
        label =
            '${l10n.chatSeen} · ${MaterialLocalizations.of(context).formatDecimal(readers.length)}';
      } else {
        final at = readers.first.readAt;
        label = at == null
            ? l10n.chatSeen
            : l10n.chatSeenAt(_seenTime(context, at));
      }
    }

    final tappable = mode == ReceiptsMode.group && seen;
    final content = SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            AppIcon(
              seen ? Icons.done_all_rounded : Icons.done_rounded,
              size: AppIconSize.md,
              color: seen ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            if (mode == ReceiptsMode.group && seen) ...[
              _AvatarStack(
                people: [
                  for (final reader in readers.take(3))
                    (avatarId: reader.avatarId, name: reader.name),
                ],
              ),
              const SizedBox(width: 2),
              AppIcon(
                Icons.chevron_right_rounded,
                size: AppIconSize.md,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ],
        ),
      ),
    );
    if (!tappable) return content;
    return InkWell(onTap: onOpenReaders, child: content);
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.people});

  final List<({String? avatarId, String name})> people;

  @override
  Widget build(BuildContext context) {
    const radius = 11.0;
    const overlap = 15.0;
    final surface = Theme.of(context).colorScheme.surfaceContainerHigh;
    return SizedBox(
      width: radius * 2 + overlap * (people.length - 1),
      height: radius * 2 + 4,
      child: Stack(
        children: [
          for (var i = people.length - 1; i >= 0; i--)
            PositionedDirectional(
              start: i * overlap,
              top: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: surface, width: 1.5),
                ),
                child: _personAvatar(
                  people[i].avatarId,
                  people[i].name,
                  radius - 1.5,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One row on the message menu (Telegram style): a heart, "2/7 Reactions"
/// (reactions / people who saw it) and the avatars of who reacted. Opens the
/// detail card, which can switch between the reactions and the seen list.
class ReactionsHeader extends StatelessWidget {
  const ReactionsHeader({
    required this.reactions,
    required this.myReaction,
    required this.onOpen,
    this.seenCount,
    super.key,
  });

  static const double height = 46;

  final List<MessageReactor> reactions;
  final String? myReaction;
  final VoidCallback onOpen;

  /// How many people saw the message (only known to the author in a group).
  final int? seenCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final format = MaterialLocalizations.of(context).formatDecimal;
    final reacted = reactions.length;
    final seen = seenCount ?? 0;
    final count = seen > 0
        ? '${format(reacted)}/${format(math.max(seen, reacted))}'
        : format(reacted);
    final people = <({String? avatarId, String name})>[];
    final seenIds = <String>{};
    for (final item in reactions) {
      if (seenIds.add(item.userId)) {
        people.add((avatarId: item.avatarId, name: item.name));
      }
      if (people.length == 3) break;
    }
    return InkWell(
      onTap: onOpen,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              AppIcon(
                Icons.favorite_border_rounded,
                size: AppIconSize.md,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  '$count ${l10n.chatReactions}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              _AvatarStack(people: people),
              const SizedBox(width: 2),
              AppIcon(
                Icons.chevron_right_rounded,
                size: AppIconSize.md,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum ReceiptsTab { reactions, seen }

/// The detail card of the message menu. It has up to two tabs:
///
/// * Reactions: who reacted with what and when (visible to every member).
/// * Seen: who saw the message and when (only for the author).
///
/// Each time carries an explicit label ("Reacted 14:32" / "Seen 14:30") so a
/// bare clock value is never ambiguous.
class ReadersPanel extends StatefulWidget {
  const ReadersPanel({
    required this.readers,
    required this.reactions,
    required this.initialTab,
    required this.showSeenTab,
    required this.accountId,
    required this.onBack,
    required this.maxHeight,
    super.key,
  });

  static const double backRowHeight = 46;
  static const double tabsHeight = 44;
  static const double rowHeight = 62;

  final List<MessageReader> readers;
  final List<MessageReactor> reactions;
  final ReceiptsTab initialTab;
  final bool showSeenTab;
  final String? accountId;
  final VoidCallback onBack;
  final double maxHeight;

  @override
  State<ReadersPanel> createState() => _ReadersPanelState();
}

class _ReadersPanelState extends State<ReadersPanel> {
  late ReceiptsTab _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final material = MaterialLocalizations.of(context);
    final hasReactions = widget.reactions.isNotEmpty;
    final tab = !widget.showSeenTab
        ? ReceiptsTab.reactions
        : !hasReactions
        ? ReceiptsTab.seen
        : _tab;
    final showTabs = widget.showSeenTab && hasReactions;

    final rows = <Widget>[];
    if (tab == ReceiptsTab.reactions) {
      for (final item in widget.reactions) {
        final isMe = item.userId == widget.accountId;
        rows.add(
          _PersonRow(
            avatar: _personAvatar(item.avatarId, item.name, 20),
            name: isMe ? '${item.name} (${l10n.chatYou})' : item.name,
            highlight: isMe,
            subtitleIcon: Icons.schedule_rounded,
            subtitle: item.reactedAt == null
                ? null
                : l10n.chatReactedAt(_seenTime(context, item.reactedAt!)),
            trailing: item.emoji,
          ),
        );
      }
    } else {
      for (final reader in widget.readers) {
        rows.add(
          _PersonRow(
            avatar: _readerAvatar(reader, 20),
            name: reader.name,
            highlight: false,
            subtitleIcon: Icons.done_all_rounded,
            subtitle: reader.readAt == null
                ? l10n.chatSeen
                : l10n.chatSeenAt(_seenTime(context, reader.readAt!)),
            trailing: reader.emoji,
          ),
        );
      }
    }

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: widget.maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: widget.onBack,
            child: SizedBox(
              height: ReadersPanel.backRowHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const AppIcon(
                      Icons.arrow_back_rounded,
                      size: AppIconSize.md,
                    ),
                    const SizedBox(width: 16),
                    Text(l10n.back, style: textTheme.bodyLarge),
                  ],
                ),
              ),
            ),
          ),
          if (showTabs)
            SizedBox(
              height: ReadersPanel.tabsHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _TabChip(
                        label:
                            '${l10n.chatReactions} ${material.formatDecimal(widget.reactions.length)}',
                        selected: tab == ReceiptsTab.reactions,
                        onTap: () =>
                            setState(() => _tab = ReceiptsTab.reactions),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _TabChip(
                        label:
                            '${l10n.chatSeen} ${material.formatDecimal(widget.readers.length)}',
                        selected: tab == ReceiptsTab.seen,
                        onTap: () => setState(() => _tab = ReceiptsTab.seen),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Container(height: 6, color: scheme.onSurface.withValues(alpha: 0.06)),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4),
              children: rows,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.surface),
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          height: 32,
          decoration: BoxDecoration(
            color: selected ? scheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.surface),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? scheme.onPrimary : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.avatar,
    required this.name,
    required this.highlight,
    required this.subtitleIcon,
    required this.subtitle,
    required this.trailing,
  });

  final Widget avatar;
  final String name;
  final bool highlight;
  final IconData subtitleIcon;
  final String? subtitle;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      height: ReadersPanel.rowHeight,
      color: highlight ? scheme.primary.withValues(alpha: 0.10) : null,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          avatar,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: highlight ? FontWeight.w600 : null,
                  ),
                ),
                if (subtitle != null)
                  Row(
                    children: [
                      AppIcon(
                        subtitleIcon,
                        size: AppIconSize.xs,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Text(trailing!, style: const TextStyle(fontSize: 22)),
          ],
        ],
      ),
    );
  }
}
