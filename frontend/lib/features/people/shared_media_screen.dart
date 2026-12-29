import 'package:university_messenger/core/widgets/list_skeleton.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/audio_player_ui.dart';
import 'package:university_messenger/features/chats/chat_strings.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/core/media/media_client.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/media/media_viewer.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_tabs.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/people/shared_media_api.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/jalali_dates.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

/// Copies [text] and confirms it, since the clipboard gives no feedback.
Future<void> copyToClipboard(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(context.l10n.copiedToClipboard)));
}

/// Everything one conversation contains, split into photo, video, file, music,
/// link and GIF galleries. Opened from the shared-media section of a profile.
class SharedMediaScreen extends ConsumerWidget {
  const SharedMediaScreen({
    required this.conversationId,
    this.initialKind,
    super.key,
  });

  static const routeName = 'chatSharedMedia';

  final String conversationId;
  final SharedMediaKind? initialKind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final summary = ref.watch(sharedMediaSummaryProvider(conversationId));
    // If the counts cannot be loaded every gallery is still reachable.
    final kinds = summary.hasError
        ? SharedMediaKind.values
        : summary.asData?.value.available;
    return Scaffold(
      appBar: IslandAppBar(title: Text(l10n.sharedMedia)),
      body: SafeArea(
        top: false,
        child: switch (kinds) {
          null => const ListSkeleton(),
          [] => _GalleryMessage(
            icon: Icons.perm_media_outlined,
            text: l10n.sharedMediaEmpty,
          ),
          final available => _GalleryTabs(
            conversationId: conversationId,
            kinds: available,
            initialKind: initialKind,
          ),
        },
      ),
    );
  }
}

/// The gallery tabs, for embedding inside another page such as a profile.
class SharedMediaTabs extends StatelessWidget {
  const SharedMediaTabs({
    required this.conversationId,
    required this.kinds,
    super.key,
  });

  final String conversationId;
  final List<SharedMediaKind> kinds;

  @override
  Widget build(BuildContext context) => _GalleryTabs(
    conversationId: conversationId,
    kinds: kinds,
    initialKind: null,
  );
}

class _GalleryTabs extends StatelessWidget {
  const _GalleryTabs({
    required this.conversationId,
    required this.kinds,
    required this.initialKind,
  });

  final String conversationId;
  final List<SharedMediaKind> kinds;
  final SharedMediaKind? initialKind;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final start = initialKind == null
        ? 0
        : kinds.indexOf(initialKind!).clamp(0, kinds.length - 1);
    return DefaultTabController(
      length: kinds.length,
      initialIndex: start,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              AppSwipeTabs(
                tabs: [
                  for (final kind in kinds)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        AppIcon(kind.icon, size: AppIconSize.md),
                        Text(kind.tabLabel(l10n), maxLines: 1),
                      ],
                    ),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    for (final kind in kinds)
                      _GalleryTab(conversationId: conversationId, kind: kind),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GalleryTab extends ConsumerStatefulWidget {
  const _GalleryTab({required this.conversationId, required this.kind});

  final String conversationId;
  final SharedMediaKind kind;

  @override
  ConsumerState<_GalleryTab> createState() => _GalleryTabState();
}

class _GalleryTabState extends ConsumerState<_GalleryTab>
    with AutomaticKeepAliveClientMixin {
  final _scroll = ScrollController();
  final _items = <SharedMediaItem>[];
  String? _cursor;
  bool _loading = true; // The first page is requested from initState.
  bool _failed = false;
  bool _loaded = false;
  int _generation = 0;

  /// Message ids of the selected music rows.
  final _selected = <String>{};

  void _toggle(SharedMediaItem item) {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      if (!_selected.remove(item.messageId)) _selected.add(item.messageId);
    });
  }

  void _play(SharedMediaItem item) {
    final controller = ref.read(audioPlayerProvider);
    String? messageOf(String mediaId) => _items
        .where((other) => other.media?.id == mediaId)
        .firstOrNull
        ?.messageId;
    controller.setQueue(
      [
        for (final other in _items.reversed)
          if (other.media != null) other.media!.id,
      ],
      (
        isAlive: () => mounted,
        showInChat: (mediaId) {
          final id = messageOf(mediaId);
          if (mounted && id != null) _openMessage(id);
        },
        forward: (mediaId) {
          final id = messageOf(mediaId);
          if (mounted && id != null) unawaited(_forward([id]));
        },
      ),
    );
    unawaited(controller.toggleResource(item.media!));
  }

  void _openMessage(String messageId) => context.go(
    Uri(
      path: '/home/chat/${widget.conversationId}',
      queryParameters: {'message': messageId},
    ).toString(),
  );

  Future<void> _forward(List<String> messageIds) async {
    final repo = ref.read(chatRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      final chats = await repo.watchConversations().first;
      if (!mounted) return;
      final target = await showDialog<String>(
        context: context,
        builder: (dialog) => SimpleDialog(
          title: Text(l10n.chatForwardTo),
          children: [
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, 'saved'),
              child: Text(l10n.savedMessages),
            ),
            for (final chat in chats)
              if (!chat.isSavedMessages &&
                  (chat.type != ConversationType.channel ||
                      ['owner', 'admin'].contains(chat.myRole)))
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(dialog, chat.id),
                  child: Text(chatTitle(l10n, chat)),
                ),
          ],
        ),
      );
      if (target == null || !mounted) return;
      final id = target == 'saved'
          ? await repo.openDm(
              ref.read(authControllerProvider).state.account!.id,
            )
          : target;
      for (final messageId in messageIds) {
        // The server copies the type and attachments from the source message.
        await repo.sendMessage(id, forwardFrom: {'message_id': messageId});
      }
      if (mounted) setState(_selected.clear);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.sharedMediaLoadError)));
    }
  }

  Widget _selectionBar() => Material(
    elevation: 2,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => setState(_selected.clear),
          ),
          Text(
            '${_selected.length}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.visibility_outlined),
            onPressed: _selected.length == 1
                ? () => _openMessage(_selected.single)
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.forward_rounded),
            onPressed: () => unawaited(
              _forward([
                for (final item in _items.reversed)
                  if (_selected.contains(item.messageId)) item.messageId,
              ]),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_loadMoreNearEnd);
    unawaited(_fetch(reset: true));
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _fetch({required bool reset}) async {
    // A newer request (e.g. a pull to refresh) makes older answers obsolete.
    final generation = ++_generation;
    try {
      final page = await fetchSharedMedia(
        ref.read(apiClientProvider),
        widget.conversationId,
        widget.kind,
        before: reset ? null : _cursor,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(page.items);
        _cursor = page.nextCursor;
        _loading = false;
        _failed = false;
        _loaded = true;
      });
      // A short first page can leave nothing to scroll, so check again.
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadMoreNearEnd());
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _start({required bool reset}) {
    setState(() {
      _loading = true;
      _failed = false;
    });
    return _fetch(reset: reset);
  }

  /// Opens the chat scrolled to the message this item was shared in.
  void _goToMessage(SharedMediaItem item) => context.go(
    Uri(
      path: '/home/chat/${widget.conversationId}',
      queryParameters: {'message': item.messageId},
    ).toString(),
  );

  void _loadMoreNearEnd() {
    if (_loading || _failed || _cursor == null || !_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 600) unawaited(_start(reset: false));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final kind = widget.kind;
    if (!_loaded) {
      return _failed
          ? _GalleryMessage(
              icon: Icons.error_outline_rounded,
              text: l10n.sharedMediaLoadError,
              onRetry: () => unawaited(_start(reset: true)),
            )
          : const ListSkeleton();
    }
    if (_items.isEmpty) {
      return _GalleryMessage(icon: kind.icon, text: l10n.sharedMediaEmpty);
    }
    final gallery = RefreshIndicator(
      onRefresh: () => _start(reset: true),
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          for (final group in _groupByMonth(_items)) ...[
            SliverToBoxAdapter(child: _MonthHeader(month: group.month)),
            if (kind.isGrid)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 132,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                  ),
                  itemCount: group.items.length,
                  itemBuilder: (_, index) => _ItemMenuRegion(
                    key: ValueKey(group.items[index].key),
                    onGoToMessage: () => _goToMessage(group.items[index]),
                    child: _GridTile(item: group.items[index], kind: kind),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                sliver: SliverList.builder(
                  itemCount: group.items.length,
                  itemBuilder: (_, index) {
                    final item = group.items[index];
                    if (kind == SharedMediaKind.audio && item.media != null) {
                      return _AudioRow(
                        key: ValueKey(item.key),
                        item: item,
                        selected: _selected.contains(item.messageId),
                        onTap: () => _selected.isEmpty
                            ? _play(item)
                            : _toggle(item),
                        onLongPress: () => _toggle(item),
                      );
                    }
                    return _ItemMenuRegion(
                      key: ValueKey(item.key),
                      onGoToMessage: () => _goToMessage(item),
                      child: kind == SharedMediaKind.links
                          ? _LinkRow(item: item)
                          : _FileRow(item: item, kind: kind),
                    );
                  },
                ),
              ),
          ],
          SliverToBoxAdapter(child: _footer(l10n)),
        ],
      ),
    );
    if (kind != SharedMediaKind.audio) return gallery;
    return PopScope(
      canPop: _selected.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(_selected.clear);
      },
      child: Column(
        children: [
          if (_selected.isEmpty) const AudioPlayerBar() else _selectionBar(),
          Expanded(child: gallery),
        ],
      ),
    );
  }

  Widget _footer(AppLocalizations l10n) {
    if (_failed) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Center(
          child: shadcn.GhostButton(
            leading: const AppIcon(Icons.refresh, size: AppIconSize.md),
            onPressed: () => unawaited(_start(reset: false)),
            child: Text(l10n.retry),
          ),
        ),
      );
    }
    return _cursor == null
        ? const SizedBox(height: 24)
        : const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox.square(
                dimension: 20,
                child: shadcn.CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
  }
}

List<({DateTime month, List<SharedMediaItem> items})> _groupByMonth(
  List<SharedMediaItem> items,
) {
  final groups = <({DateTime month, List<SharedMediaItem> items})>[];
  for (final item in items) {
    final month = jalaliMonthStart(item.createdAt);
    if (groups.isEmpty || groups.last.month != month) {
      groups.add((month: month, items: <SharedMediaItem>[]));
    }
    groups.last.items.add(item);
  }
  return groups;
}

/// Long-press (touch) or right-click (mouse) menu for one gallery item.
class _ItemMenuRegion extends StatelessWidget {
  const _ItemMenuRegion({
    required this.onGoToMessage,
    required this.child,
    super.key,
  });

  final VoidCallback onGoToMessage;
  final Widget child;

  Future<void> _showSheet(BuildContext context) async {
    unawaited(HapticFeedback.selectionClick());
    final go = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppActionRow(
                leading: const AppIcon(Icons.visibility_outlined),
                title: Text(sheet.l10n.goToMessage),
                onPressed: () => Navigator.pop(sheet, true),
              ),
            ],
          ),
        ),
      ),
    );
    if (go == true) onGoToMessage();
  }

  Future<void> _showMenu(BuildContext context, Offset position) async {
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final go = await showMenu<bool>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(position.dx, position.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem<bool>(
          value: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              const AppIcon(Icons.visibility_outlined, size: AppIconSize.md),
              Text(context.l10n.goToMessage),
            ],
          ),
        ),
      ],
    );
    if (go == true) onGoToMessage();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    customSemanticsActions: {
      CustomSemanticsAction(label: context.l10n.goToMessage): onGoToMessage,
    },
    child: GestureDetector(
      onLongPress: () => unawaited(_showSheet(context)),
      onSecondaryTapUp: (details) =>
          unawaited(_showMenu(context, details.globalPosition)),
      child: child,
    ),
  );
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 8),
        child: Text(
          context.l10n.jalaliMonth(month),
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

Future<void> _openMedia(
  BuildContext context,
  WidgetRef ref,
  MediaResource media,
  String fallbackTitle,
) => openMediaViewer(
  context,
  client: ref.read(mediaClientProvider),
  mediaId: media.id,
  title: media.originalName ?? fallbackTitle,
  resource: media,
  imageBytes: media.isImage
      ? ref
            .read(mediaBytesProvider((id: media.id, category: null)))
            .valueOrNull
      : null,
);

class _GridTile extends ConsumerWidget {
  const _GridTile({required this.item, required this.kind, super.key});

  final SharedMediaItem item;
  final SharedMediaKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = item.media!;
    final label = media.originalName ?? kind.tabLabel(context.l10n);
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.control),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (kind == SharedMediaKind.videos)
              _VideoCover(media: media)
            else
              ExcludeSemantics(child: MediaThumbnail(media.id, label: label)),
            Positioned.fill(
              child: InkWell(
                onTap: () => _openMedia(context, ref, media, label),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Videos have no generated preview frame, so the tile says what it is.
class _VideoCover extends StatelessWidget {
  const _VideoCover({required this.media});

  final MediaResource media;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final duration = media.duration;
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: colors.secondaryContainer),
          Center(
            child: AppIcon(
              Icons.play_circle_fill_rounded,
              size: AppIconSize.xxl,
              color: colors.onSecondaryContainer,
            ),
          ),
          PositionedDirectional(
            start: 6,
            bottom: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  duration == null
                      ? formatMediaSize(l10n, media.size)
                      : _clock(l10n.localeName, duration),
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _clock(String locale, double seconds) {
  final total = seconds.round();
  final minutes = NumberFormat.decimalPattern(locale).format(total ~/ 60);
  final rest = NumberFormat('00', locale).format(total % 60);
  return '$minutes:$rest';
}

/// A tinted rounded square that names the kind of a list row.
class _KindBadge extends StatelessWidget {
  const _KindBadge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: SizedBox.square(
        dimension: 44,
        child: AppIcon(icon, color: colors.onSecondaryContainer),
      ),
    );
  }
}

class _AudioRow extends ConsumerWidget {
  const _AudioRow({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    super.key,
  });

  final SharedMediaItem item;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final controller = ref.watch(audioPlayerProvider);
    final media = item.media!;
    // Tags are known after the first play; until then use "Artist - Title".
    final file = (media.originalName ?? l10n.audio).replaceFirst(
      RegExp(r'\.\w{2,4}$'),
      '',
    );
    final dash = file.indexOf(' - ');
    final tags = controller.tags[media.id];
    final title =
        tags?.title ?? (dash < 0 ? file : file.substring(dash + 3));
    final artist =
        tags?.artist ??
        (dash < 0
            ? (Localizations.localeOf(context).languageCode == 'fa'
                  ? 'هنرمند ناشناس'
                  : 'Unknown artist')
            : file.substring(0, dash));
    final duration = media.duration != null
        ? Duration(seconds: media.duration!.round())
        : controller.durations[media.id];
    unawaited(controller.loadCover(media.id));
    final cover = selected ? null : controller.covers[media.id];
    final current = controller.isCurrent(media.id);
    return ListTile(
      selected: selected,
      selectedTileColor: scheme.primaryContainer.withValues(alpha: 0.4),
      onTap: onTap,
      onLongPress: onLongPress,
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: scheme.primary,
        backgroundImage: cover == null ? null : MemoryImage(cover),
        onBackgroundImageError: cover == null ? null : (_, _) {},
        child: Icon(
          selected
              ? Icons.check_rounded
              : current
              ? Icons.graphic_eq_rounded
              : Icons.play_arrow_rounded,
          color: cover == null ? scheme.onPrimary : Colors.white,
          // Keeps the play state readable on a light cover.
          shadows: cover == null
              ? null
              : const [Shadow(color: Colors.black87, blurRadius: 8)],
        ),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: duration == null
          ? null
          : Text(
              '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}',
              textDirection: TextDirection.ltr,
            ),
    );
  }
}

class _FileRow extends ConsumerWidget {
  const _FileRow({required this.item, required this.kind, super.key});

  final SharedMediaItem item;
  final SharedMediaKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final media = item.media!;
    final title = media.originalName ?? kind.tabLabel(l10n);
    final date = l10n.jalaliDate(item.createdAt);
    return Row(
      children: [
        Expanded(
          child: AppActionRow(
            onPressed: () => _openMedia(context, ref, media, title),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            leading: _KindBadge(icon: mediaKindIcon(media.kind)),
            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${formatMediaSize(l10n, media.size)} · $date'),
          ),
        ),
        MediaDownloadButton(
          key: ValueKey(media.id),
          client: ref.watch(mediaClientProvider),
          mediaId: media.id,
          resource: media,
        ),
      ],
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.item, super.key});

  final SharedMediaItem item;

  static String _host(String url) {
    final uri = Uri.tryParse(url.startsWith('www.') ? 'https://$url' : url);
    final host = uri?.host ?? '';
    return host.isEmpty ? url : host;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final url = item.url!;
    final text = item.text;
    final date = l10n.jalaliDate(item.createdAt);
    return Row(
      children: [
        Expanded(
          child: AppActionRow(
            onPressed: () => copyToClipboard(context, url),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            leading: const _KindBadge(icon: Icons.link_rounded),
            title: Text(
              _host(url),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.ltr,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(color: colors.primary),
                ),
                if (text != null && text.isNotEmpty && text != url)
                  Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
                Text(date),
              ],
            ),
          ),
        ),
        AppIconButton(
          tooltip: l10n.copyLink,
          icon: const AppIcon(Icons.copy_outlined, size: AppIconSize.md),
          onPressed: () => copyToClipboard(context, url),
        ),
      ],
    );
  }
}

class _GalleryMessage extends StatelessWidget {
  const _GalleryMessage({required this.icon, required this.text, this.onRetry});

  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            CircleAvatar(
              radius: 48,
              backgroundColor: theme.colorScheme.primary.withValues(
                alpha: 0.12,
              ),
              child: AppIcon(
                icon,
                size: AppIconSize.display,
                color: theme.colorScheme.primary,
              ),
            ),
            Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (onRetry != null)
              shadcn.GhostButton(
                onPressed: onRetry,
                child: Text(context.l10n.retry),
              ),
          ],
        ),
      ),
    );
  }
}
