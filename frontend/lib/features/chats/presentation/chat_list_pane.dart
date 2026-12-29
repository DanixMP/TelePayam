import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/audio_player_ui.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_tabs.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/chats/chat_strings.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/features/chats/presentation/chat_activity.dart';
import 'package:university_messenger/features/chats/presentation/drag_select.dart';
import 'package:university_messenger/features/chats/presentation/chat_management.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/jalali_dates.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

enum _InboxSyncStatus { connecting, updating, ready }

enum ChatCategory {
  all(Icons.forum_outlined),
  personal(Icons.chat_bubble_outline_rounded),
  groups(Icons.group_rounded),
  channels(Icons.campaign_rounded),
  academic(Icons.school_rounded);

  const ChatCategory(this.icon);

  final IconData icon;

  bool matches(ChatConversation conversation) => switch (this) {
    all => true,
    personal =>
      conversation.type == ConversationType.dm && !conversation.isSavedMessages,
    groups => conversation.type == ConversationType.group,
    channels =>
      conversation.type == ConversationType.channel &&
          !conversation.isProfessorChannel,
    academic => conversation.isProfessorChannel,
  };

  String label(AppLocalizations l10n) => switch (this) {
    all => l10n.allMessages,
    personal => l10n.personalMessages,
    groups => l10n.groups,
    channels => l10n.channels,
    academic => l10n.academicChannels,
  };

  (String, String) emptyMessage(AppLocalizations l10n) => switch (this) {
    all || personal => (l10n.noChats, l10n.noChatsBody),
    groups => (l10n.noGroups, l10n.noGroupsBody),
    channels => (l10n.noChannels, l10n.noChannelsBody),
    academic => (l10n.noAcademicChannels, l10n.noAcademicChannelsBody),
  };
}

class ChatListPane extends ConsumerStatefulWidget {
  const ChatListPane({
    required this.onSelected,
    this.selectedConversationId,
    this.navigationMenu,
    this.onUniversityServices,
    this.searchOnly = false,
    this.archivedOnly = false,
    super.key,
  });

  final ValueChanged<String> onSelected;
  final String? selectedConversationId;
  final Widget? navigationMenu;
  final VoidCallback? onUniversityServices;
  final bool searchOnly;

  /// Lists only archived chats, with its own header and back button.
  final bool archivedOnly;

  @override
  ConsumerState<ChatListPane> createState() => _ChatListPaneState();
}

class _ChatListPaneState extends ConsumerState<ChatListPane> {
  final _searchController = TextEditingController();
  final Set<String> _selected = {};
  Timer? _syncRetryTimer;
  var _retryBusy = false;

  bool get _selecting => _selected.isNotEmpty;

  @override
  void dispose() {
    _syncRetryTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _syncRetryTimerFor(bool connecting) {
    if (!connecting) {
      _syncRetryTimer?.cancel();
      _syncRetryTimer = null;
      return;
    }
    _syncRetryTimer ??= Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(_retrySync()),
    );
  }

  Future<void> _retrySync() async {
    if (!mounted || _retryBusy) return;
    _retryBusy = true;
    try {
      final auth = ref.read(authControllerProvider).state;
      if (auth.isCheckingSession) return;
      if (auth.errorCode == 'network_error') {
        await ref.read(authControllerProvider.notifier).retryBootstrap();
        if (!mounted) return;
        if (ref.read(authControllerProvider).state.errorCode ==
            'network_error') {
          return;
        }
        ref.invalidate(chatInitializationProvider);
        return;
      }
      final initialization = ref.read(chatInitializationProvider);
      if (initialization.hasError && !initialization.isLoading) {
        ref.invalidate(chatInitializationProvider);
      }
    } finally {
      _retryBusy = false;
    }
  }

  void _toggleSelection(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_selected.add(id)) _selected.remove(id);
    });
  }

  void _clearSelection() {
    if (_selected.isNotEmpty) setState(_selected.clear);
  }

  List<ChatConversation> _selectedChats(List<ChatConversation> all) =>
      all.where((chat) => _selected.contains(chat.id)).toList(growable: false);

  ChatManagement _management() =>
      ChatManagement(context: context, ref: ref, onRemoved: _onRemoved);

  void _onRemoved(Set<String> ids) {
    if (!mounted) return;
    setState(() => _selected.removeAll(ids));
    // In split view the open chat is gone; return to the empty selection.
    final open = widget.selectedConversationId;
    if (open != null && ids.contains(open)) context.go('/home');
  }

  /// Runs [action] on the current selection and leaves selection mode first,
  /// as Telegram does, so the list can react to the change underneath.
  Future<void> _actOnSelection(
    List<ChatConversation> all,
    Future<void> Function(
      ChatManagement management,
      List<ChatConversation> chats,
    )
    action,
  ) {
    final chats = _selectedChats(all);
    final management = _management();
    _clearSelection();
    return action(management, chats);
  }

  Future<void> _showContextMenu(ChatConversation chat, Offset position) async {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    PopupMenuItem<String> item(
      String value,
      IconData icon,
      String label, {
      bool destructive = false,
    }) => PopupMenuItem<String>(
      value: value,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          AppIcon(
            icon,
            size: AppIconSize.md,
            color: destructive ? scheme.error : null,
          ),
          Text(
            label,
            style: destructive ? TextStyle(color: scheme.error) : null,
          ),
        ],
      ),
    );
    final result = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(position.dx, position.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: [
        if (chat.canPin)
          chat.isPinned
              ? item('unpin', Icons.push_pin, l10n.chatUnpin)
              : item('pin', Icons.push_pin_outlined, l10n.chatPin),
        if (chat.canArchive && !chat.isArchived)
          item('archive', Icons.archive_outlined, l10n.chatArchive),
        if (chat.isArchived)
          item('unarchive', Icons.unarchive_outlined, l10n.chatUnarchive),
        if (chat.canClearHistory)
          item(
            'clear_history',
            Icons.delete_sweep_outlined,
            l10n.chatClearHistory,
          ),
        if (chat.canDelete)
          item(
            'delete_chat',
            Icons.delete_outline_rounded,
            l10n.chatDeleteChat,
            destructive: true,
          ),
        if (chat.canLeave)
          item(
            'leave_chat',
            Icons.logout_outlined,
            l10n.chatLeaveChat,
            destructive: true,
          ),
      ],
    );
    if (result == null || !mounted) return;
    final management = _management();
    switch (result) {
      case 'pin' || 'unpin':
        await management.togglePin([chat]);
      case 'archive':
        await management.setArchived([chat], true);
      case 'unarchive':
        await management.setArchived([chat], false);
      case 'clear_history':
        await management.clearHistory(chat);
      case 'delete_chat':
        await management.delete([chat]);
      case 'leave_chat':
        await management.leave(chat);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final searchOnly = widget.searchOnly;
    final archivedOnly = widget.archivedOnly;
    final initialization = ref.watch(chatInitializationProvider);
    final authState = ref.watch(authControllerProvider).state;
    final connecting =
        authState.errorCode == 'network_error' ||
        (initialization.hasError && !initialization.isLoading);
    final updating =
        !connecting &&
        (authState.isCheckingSession || initialization.isLoading);
    final syncStatus = connecting
        ? _InboxSyncStatus.connecting
        : updating
        ? _InboxSyncStatus.updating
        : _InboxSyncStatus.ready;
    _syncRetryTimerFor(connecting);
    final allChats =
        ref.watch(conversationsProvider).valueOrNull ??
        const <ChatConversation>[];
    // Drop selected chats that disappeared (deleted here or on another device).
    ref.listen<AsyncValue<List<ChatConversation>>>(conversationsProvider, (
      _,
      next,
    ) {
      final ids = next.valueOrNull?.map((chat) => chat.id).toSet();
      if (ids != null && _selected.any((id) => !ids.contains(id))) {
        setState(() => _selected.removeWhere((id) => !ids.contains(id)));
      }
    });
    final colors = Theme.of(context).colorScheme;
    final canFindById = searchOnly && authState.account?.role.canChat == true;

    Widget buildList(
      AsyncValue<List<ChatConversation>> conversations, {
      ChatCategory? category,
    }) {
      return conversations.when(
        loading: () => const _ListSkeleton(),
        error: (_, _) =>
            _ListNotice(icon: Icons.cloud_off_rounded, title: l10n.syncError),
        data: (items) {
          final archived = items
              .where((item) => item.isArchived)
              .toList(growable: false);
          final visible = items
              .where(
                (item) => archivedOnly
                    ? item.isArchived
                    // Search also finds archived chats; the inbox hides them.
                    : searchOnly || !item.isArchived,
              )
              .where(
                category == null || category == ChatCategory.all
                    ? (_) => true
                    : category.matches,
              )
              .toList(growable: false);
          final showArchived =
              !archivedOnly &&
              !searchOnly &&
              category == ChatCategory.all &&
              archived.isNotEmpty;
          if (visible.isEmpty && !showArchived) {
            final (title, body) = archivedOnly
                ? (l10n.chatArchivedEmptyTitle, l10n.chatArchivedEmptyBody)
                : category?.emptyMessage(l10n) ?? (l10n.noSearchResults, null);
            return _ListNotice(
              icon: archivedOnly
                  ? Icons.archive_outlined
                  : category == null
                  ? Icons.search_off_rounded
                  : Icons.chat_bubble_outline_rounded,
              title: title,
              body: body,
            );
          }
          final headerCount = showArchived ? 1 : 0;
          return RefreshIndicator(
            onRefresh: ref.read(chatRepositoryProvider).refreshConversations,
            child: DragSelect(
              ids: [for (final item in visible) item.id],
              selected: _selected,
              onChanged: (ids) => setState(() {
                _selected
                  ..clear()
                  ..addAll(ids);
              }),
              child: ListView.builder(
                key: category == null
                    ? null
                    : PageStorageKey<ChatCategory>(category),
                // Adjacent pages can be visible at the same time.
                primary: category == null ? null : false,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: visible.length + headerCount,
                itemBuilder: (context, index) {
                  if (showArchived && index == 0) {
                    return _ArchivedRow(
                      archived: archived,
                      onTap: () => context.push('/home/archived'),
                    );
                  }
                  final item = visible[index - headerCount];
                  final tile = DragSelectItem(
                    id: item.id,
                    child: _ConversationTile(
                      conversation: item,
                      selected: widget.selectedConversationId == item.id,
                      checked: _selected.contains(item.id),
                      selectionMode: _selecting,
                      showArchivedBadge: !archivedOnly,
                      onTap: () => _selecting
                          ? _toggleSelection(item.id)
                          : widget.onSelected(item.id),
                      onLongPress: () => _toggleSelection(item.id),
                      onContextMenu: (position) =>
                          _showContextMenu(item, position),
                    ),
                  );
                  return tile;
                },
              ),
            ),
          );
        },
      );
    }

    final Widget body;
    if (archivedOnly) {
      body = buildList(ref.watch(conversationsProvider));
    } else if (searchOnly) {
      final query = ref.watch(chatSearchProvider).trim();
      body = query.isEmpty
          ? _ListNotice(icon: Icons.search_rounded, title: l10n.searchChats)
          : buildList(ref.watch(chatSearchResultsProvider));
    } else {
      final conversations = ref.watch(conversationsProvider);
      body = TabBarView(
        children: [
          for (final category in ChatCategory.values)
            Builder(
              key: ValueKey(category),
              builder: (_) => buildList(conversations, category: category),
            ),
        ],
      );
    }

    void setSearchQuery(String value) {
      ref.read(chatSearchProvider.notifier).state = value;
    }

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _clearSelection();
      },
      child: ColoredBox(
        color: colors.surface,
        child: Column(
          children: [
            SizedBox(
              height: IslandAppBar.height,
              child: _selecting
                  ? _SelectionBar(
                      chats: _selectedChats(allChats),
                      onClose: _clearSelection,
                      onPin: () => _actOnSelection(
                        allChats,
                        (management, chats) => management.togglePin(chats),
                      ),
                      onArchive: (archive) => _actOnSelection(
                        allChats,
                        (management, chats) =>
                            management.setArchived(chats, archive),
                      ),
                      onDelete: () => _actOnSelection(
                        allChats,
                        (management, chats) => management.delete(chats),
                      ),
                      onClearHistory: () => _actOnSelection(
                        allChats,
                        (management, chats) =>
                            management.clearHistory(chats.first),
                      ),
                      onLeave: () => _actOnSelection(
                        allChats,
                        (management, chats) => management.leave(chats.first),
                      ),
                    )
                  : archivedOnly
                  ? CenteredToolbar(
                      leading: [
                        ToolbarAction(
                          child: AppBackButton(
                            onPressed: () => context.canPop()
                                ? context.pop()
                                : context.go('/home'),
                          ),
                        ),
                      ],
                      title: ToolbarTitle(
                        child: Text(
                          l10n.chatArchivedChats,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    )
                  : searchOnly
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: Semantics(
                              label: l10n.searchChats,
                              child: shadcn.TextField(
                                controller: _searchController,
                                autofocus: true,
                                keyboardType: TextInputType.text,
                                textInputAction: TextInputAction.search,
                                placeholder: ExcludeSemantics(
                                  child: Text(
                                    l10n.searchChats,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                borderRadius: BorderRadius.circular(24),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                features: const [
                                  shadcn.InputLeadingFeature(
                                    AppIcon(
                                      shadcn.LucideIcons.search,
                                      size: AppIconSize.md,
                                    ),
                                  ),
                                ],
                                onChanged: setSearchQuery,
                              ),
                            ),
                          ),
                          ToolbarAction(
                            child: AppIconButton(
                              tooltip: l10n.clearSearch,
                              onPressed: () {
                                _searchController.clear();
                                setSearchQuery('');
                              },
                              icon: const AppIcon(
                                shadcn.LucideIcons.x,
                                size: AppIconSize.lg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : CenteredToolbar(
                      leading: [
                        if (widget.navigationMenu case final menu?)
                          ToolbarAction(child: menu),
                      ],
                      title: ToolbarTitle(
                        child: _InboxTitle(status: syncStatus, labels: l10n),
                      ),
                      actions: [
                        if (widget.onUniversityServices
                            case final openServices?)
                          ToolbarAction(
                            child: AppIconButton(
                              tooltip: l10n.universityServices,
                              onPressed: openServices,
                              icon: const AppIcon(
                                Icons.account_balance_outlined,
                              ),
                            ),
                          ),
                        ToolbarAction(
                          child: AppIconButton(
                            tooltip: l10n.searchChats,
                            onPressed: () => context.push('/home/search'),
                            icon: const AppIcon(
                              shadcn.LucideIcons.search,
                              size: AppIconSize.lg,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
            if (searchOnly || archivedOnly)
              const shadcn.Divider()
            else
              _ChatCategoryBar(labels: l10n, chats: allChats),
            if (!searchOnly &&
                !archivedOnly &&
                widget.selectedConversationId == null)
              const AudioPlayerBar(),
            if (canFindById)
              AppActionRow(
                leading: const AppIcon(Icons.alternate_email),
                title: Text(context.l10n.findById),
                onPressed: () => context.push(
                  Uri(
                    path: '/home/find',
                    queryParameters: {'q': _searchController.text},
                  ).toString(),
                ),
              ),
            if ((searchOnly || archivedOnly) && initialization.hasError)
              shadcn.Alert(
                leading: const AppIcon(
                  Icons.cloud_off_rounded,
                  size: AppIconSize.md,
                ),
                title: Text(context.l10n.syncError),
                content: shadcn.GhostButton(
                  onPressed: () => ref.invalidate(chatInitializationProvider),
                  child: Text(context.l10n.retry),
                ),
              ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _InboxTitle extends StatelessWidget {
  const _InboxTitle({required this.status, required this.labels});

  final _InboxSyncStatus status;
  final AppLocalizations labels;

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      _InboxSyncStatus.connecting => labels.connecting,
      _InboxSyncStatus.updating => labels.updating,
      _InboxSyncStatus.ready => labels.chats,
    };
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(
        context,
      ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
    );
    if (status == _InboxSyncStatus.ready) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox.square(
          dimension: 18,
          child: shadcn.CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 8),
        Flexible(child: text),
      ],
    );
  }
}

class _ChatCategoryBar extends StatelessWidget {
  const _ChatCategoryBar({required this.labels, required this.chats});

  final List<ChatConversation> chats;

  /// Unarchived chats of [category] that have unread messages.
  int _unread(ChatCategory category) => chats
      .where((chat) => !chat.isArchived && chat.unreadCount > 0)
      .where(category == ChatCategory.all ? (_) => true : category.matches)
      .length;

  final AppLocalizations labels;

  @override
  Widget build(BuildContext context) => AppSwipeTabs(
    tabs: [
      for (final category in ChatCategory.values)
        Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            AppIcon(category.icon, size: AppIconSize.md),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Flexible(
                  child: Text(
                    category.label(labels),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_unread(category) > 0)
                  _CountBadge(count: _unread(category)),
              ],
            ),
          ],
        ),
    ],
  );
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.chats,
    required this.onClose,
    required this.onPin,
    required this.onArchive,
    required this.onDelete,
    required this.onClearHistory,
    required this.onLeave,
  });

  final List<ChatConversation> chats;
  final VoidCallback onClose;
  final VoidCallback onPin;
  final ValueChanged<bool> onArchive;
  final VoidCallback onDelete;
  final VoidCallback onClearHistory;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = MaterialLocalizations.of(context).formatDecimal(chats.length);
    final pinnable = chats.where((chat) => chat.canPin).toList();
    final allPinned = pinnable.isNotEmpty && pinnable.every((c) => c.isPinned);
    final allArchived = chats.isNotEmpty && chats.every((c) => c.isArchived);
    final canArchive = chats.any((chat) => chat.canArchive || chat.isArchived);
    final canDelete = chats.isNotEmpty && chats.every((chat) => chat.canDelete);
    final single = chats.length == 1 ? chats.first : null;
    final canClear = single?.canClearHistory == true;
    final canLeave = single?.canLeave == true;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        spacing: 8,
        children: [
          ToolbarAction(
            child: AppIconButton(
              tooltip: l10n.close,
              onPressed: onClose,
              icon: const AppIcon(shadcn.LucideIcons.x, size: AppIconSize.lg),
            ),
          ),
          Expanded(
            child: ToolbarTitle(
              child: Semantics(
                liveRegion: true,
                label: l10n.chatsSelected(count),
                child: ExcludeSemantics(
                  child: Text(
                    count,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          ToolbarIsland(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (pinnable.isNotEmpty)
                  AppIconButton(
                    size: 44,
                    tooltip: allPinned ? l10n.chatUnpin : l10n.chatPin,
                    onPressed: onPin,
                    icon: AppIcon(
                      allPinned ? Icons.push_pin : Icons.push_pin_outlined,
                      size: AppIconSize.md,
                    ),
                  ),
                if (canArchive)
                  AppIconButton(
                    size: 44,
                    tooltip: allArchived
                        ? l10n.chatUnarchive
                        : l10n.chatArchive,
                    onPressed: () => onArchive(!allArchived),
                    icon: AppIcon(
                      allArchived
                          ? Icons.unarchive_outlined
                          : Icons.archive_outlined,
                      size: AppIconSize.md,
                    ),
                  ),
                if (canDelete)
                  AppIconButton(
                    size: 44,
                    tooltip: l10n.chatDeleteChat,
                    onPressed: onDelete,
                    icon: AppIcon(
                      Icons.delete_outline_rounded,
                      size: AppIconSize.md,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if (canClear || canLeave)
                  PopupMenuButton<String>(
                    tooltip: l10n.chatMoreActions,
                    icon: const AppIcon(
                      Icons.more_vert_rounded,
                      size: AppIconSize.md,
                    ),
                    onSelected: (value) =>
                        value == 'leave' ? onLeave() : onClearHistory(),
                    itemBuilder: (context) => [
                      if (canClear)
                        PopupMenuItem<String>(
                          value: 'clear',
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 12,
                            children: [
                              const AppIcon(
                                Icons.delete_sweep_outlined,
                                size: AppIconSize.md,
                              ),
                              Text(l10n.chatClearHistory),
                            ],
                          ),
                        ),
                      if (canLeave)
                        PopupMenuItem<String>(
                          value: 'leave',
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 12,
                            children: [
                              AppIcon(
                                Icons.logout_outlined,
                                size: AppIconSize.md,
                                color: Theme.of(context).colorScheme.error,
                              ),
                              Text(
                                l10n.chatLeaveChat,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.selected,
    required this.checked,
    required this.selectionMode,
    required this.showArchivedBadge,
    required this.onTap,
    required this.onLongPress,
    required this.onContextMenu,
  });

  final ChatConversation conversation;

  /// The chat currently open in split view.
  final bool selected;

  /// Part of the multi-selection.
  final bool checked;
  final bool selectionMode;
  final bool showArchivedBadge;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final ValueChanged<Offset> onContextMenu;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final Widget avatar =
        conversation.type == ConversationType.dm && conversation.peerId != null
        ? PresenceAvatar(
            userId: conversation.peerId!,
            id: conversation.avatarId,
            isOnline: conversation.peerIsOnline,
            radius: 27,
            fallback: CircleAvatar(
              radius: 27,
              backgroundColor: _avatarColor(conversation.id, scheme),
              child: const AppIcon(
                Icons.person_rounded,
                size: AppIconSize.lg,
                color: Colors.white,
              ),
            ),
          )
        : ContactAvatar(
            id: conversation.avatarId,
            radius: 27,
            fallback: CircleAvatar(
              radius: 27,
              backgroundColor: _avatarColor(conversation.id, scheme),
              child: AppIcon(
                switch (conversation.type) {
                  ConversationType.channel => Icons.campaign_rounded,
                  ConversationType.group => Icons.group_rounded,
                  ConversationType.dm => Icons.person_rounded,
                },
                size: AppIconSize.lg,
                color: Colors.white,
              ),
            ),
          );

    // The finger gesture lives in DragSelect; this keeps the accessible action.
    return GestureDetector(
      onSecondaryTapUp: (details) => onContextMenu(details.globalPosition),
      child: Semantics(
        onLongPress: onLongPress,
        child: ColoredBox(
          // A faint tint sets the pinned block apart without adding chrome.
          color: conversation.isPinned
              ? scheme.onSurface.withValues(alpha: 0.04)
              : Colors.transparent,
          child: AppActionRow(
            selected: selected || checked,
            showCheck: false,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            leading: Stack(
              clipBehavior: Clip.none,
              children: [
                avatar,
                if (checked)
                  PositionedDirectional(
                    end: -2,
                    bottom: -2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.surface, width: 2),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: AppIcon(
                          Icons.check_rounded,
                          size: AppIconSize.xs,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    chatTitle(l10n, conversation),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (conversation.isProfessorChannel) ...[
                  const SizedBox(width: 4),
                  AppIcon(
                    Icons.verified_rounded,
                    size: AppIconSize.xs,
                    color: scheme.primary,
                  ),
                ],
                if (showArchivedBadge && conversation.isArchived) ...[
                  const SizedBox(width: 4),
                  AppIcon(
                    Icons.archive_outlined,
                    size: AppIconSize.xs,
                    color: scheme.outline,
                  ),
                ],
              ],
            ),
            subtitle: ChatActivityText(
              conversationId: conversation.id,
              isGroup: conversation.type != ConversationType.dm,
              idle: Consumer(
                builder: (context, ref, _) {
                  final myId = ref
                      .watch(authControllerProvider)
                      .state
                      .account
                      ?.id;
                  final preview = chatPreview(l10n, conversation);
                  final senderId = conversation.lastMessageSenderId;
                  final mine = senderId != null && senderId == myId;
                  final name = conversation.lastMessageSenderName;
                  final showName =
                      preview != null &&
                      !mine &&
                      name != null &&
                      conversation.type == ConversationType.group;
                  return Row(
                    spacing: 4,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              if (showName)
                                TextSpan(
                                  text: '$name: ',
                                  style: TextStyle(color: scheme.primary),
                                ),
                              TextSpan(
                                text:
                                    preview ??
                                    chatTypeLabel(l10n, conversation.type),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            trailing: SizedBox(
              width: 80,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (conversation.lastMessageAt != null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      spacing: 3,
                      children: [
                        Consumer(
                          builder: (context, ref, _) {
                            final myId = ref
                                .watch(authControllerProvider)
                                .state
                                .account
                                ?.id;
                            final senderId = conversation.lastMessageSenderId;
                            if (senderId == null ||
                                senderId != myId ||
                                conversation.type != ConversationType.dm ||
                                conversation.isSavedMessages) {
                              return const SizedBox.shrink();
                            }
                            final sequence = conversation.lastMessageSequence;
                            // Read receipts are kept by the repository, not in
                            // the stored conversation row.
                            final peerRead =
                                ref
                                    .watch(
                                      peerReadSequenceProvider(conversation.id),
                                    )
                                    .valueOrNull ??
                                0;
                            return AppIcon(
                              sequence == null
                                  ? Icons.schedule_rounded
                                  : peerRead >= sequence ||
                                        conversation.peerLastReadSequence >=
                                            sequence
                                  ? Icons.done_all_rounded
                                  : Icons.done_rounded,
                              size: AppIconSize.xs,
                              color: scheme.primary,
                            );
                          },
                        ),
                        Flexible(
                          child: Text(
                            _relativeTime(context, conversation.lastMessageAt!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: conversation.unreadCount > 0
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      if (conversation.isPinned)
                        Semantics(
                          label: l10n.chatPinned,
                          child: AppIcon(
                            Icons.push_pin,
                            size: AppIconSize.xs,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      if (conversation.unreadCount > 0)
                        _CountBadge(count: conversation.unreadCount),
                    ],
                  ),
                ],
              ),
            ),
            onPressed: onTap,
          ),
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // A fixed height keeps one digit a circle; longer counts become a pill.
    return Container(
      height: 20,
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          MaterialLocalizations.of(context).formatDecimal(count),
          maxLines: 1,
          style: TextStyle(
            color: scheme.onPrimary,
            fontSize: AppTextSize.caption,
            height: 1,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Entry to the archive, shown above the inbox like Telegram's archive folder.
class _ArchivedRow extends StatelessWidget {
  const _ArchivedRow({required this.archived, required this.onTap});

  final List<ChatConversation> archived;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final unreadChats = archived.where((chat) => chat.unreadCount > 0).length;
    final separator = l10n.localeName.startsWith('fa') ? '، ' : ', ';
    return AppActionRow(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      leading: CircleAvatar(
        radius: 27,
        backgroundColor: scheme.surfaceContainerHighest,
        child: AppIcon(
          Icons.archive_outlined,
          size: AppIconSize.lg,
          color: scheme.onSurfaceVariant,
        ),
      ),
      title: Text(
        l10n.chatArchivedChats,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        archived.take(3).map((chat) => chatTitle(l10n, chat)).join(separator),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      // Archived chats stay archived when messages arrive, so unread ones are
      // surfaced here instead of being silently missed.
      trailing: unreadChats > 0
          ? _CountBadge(count: unreadChats)
          : Text(
              MaterialLocalizations.of(context).formatDecimal(archived.length),
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
      onPressed: onTap,
    );
  }
}

/// Placeholder rows shaped like conversations while the inbox loads.
class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget bar(double width) => Container(
      width: width,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
    );
    return ExcludeSemantics(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 8,
        itemBuilder: (context, index) => Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              CircleAvatar(radius: 27, backgroundColor: color),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [bar(120), bar(index.isEven ? 200 : 160)],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListNotice extends StatelessWidget {
  const _ListNotice({required this.icon, required this.title, this.body});

  final IconData icon;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 48,
              backgroundColor: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.12),
              child: AppIcon(
                icon,
                size: AppIconSize.display,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center),
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Color _avatarColor(String id, ColorScheme scheme) {
  final palette = [
    scheme.primary,
    const Color(0xFF6A5ACD),
    const Color(0xFF16885A),
    const Color(0xFFB45F06),
  ];
  return palette[id.hashCode.abs() % palette.length];
}

String _relativeTime(BuildContext context, DateTime date) {
  final now = DateTime.now();
  final local = date.toLocal();
  if (now.difference(local).inMinutes < 1) return context.l10n.justNow;
  if (DateUtils.isSameDay(now, local)) {
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
  }
  if (DateUtils.isSameDay(now.subtract(const Duration(days: 1)), local)) {
    return context.l10n.yesterday;
  }
  return context.l10n.jalaliDate(local);
}
