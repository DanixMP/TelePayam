import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_dialog.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_tabs.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/chats/chat_strings.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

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
    super.key,
  });

  final ValueChanged<String> onSelected;
  final String? selectedConversationId;
  final Widget? navigationMenu;
  final VoidCallback? onUniversityServices;
  final bool searchOnly;

  @override
  ConsumerState<ChatListPane> createState() => _ChatListPaneState();
}

class _ChatListPaneState extends ConsumerState<ChatListPane> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openArchived(List<ChatConversation> archived) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text(
                  context.l10n.chatArchived,
                  style: Theme.of(sheetContext).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: archived.length,
                  itemBuilder: (context, index) {
                    final item = archived[index];
                    return _ConversationTile(
                      conversation: item,
                      selected: false,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        widget.onSelected(item.id);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final searchOnly = widget.searchOnly;
    final initialization = ref.watch(chatInitializationProvider);
    final colors = Theme.of(context).colorScheme;
    final canFindById =
        searchOnly &&
        ref.watch(authControllerProvider).state.account?.role.canChat == true;

    Widget buildList(
      AsyncValue<List<ChatConversation>> conversations, {
      ChatCategory? category,
    }) {
      return conversations.when(
        loading: () => const Center(child: shadcn.CircularProgressIndicator()),
        error: (_, _) =>
            _ListNotice(icon: Icons.cloud_off_rounded, title: l10n.syncError),
        data: (items) {
          final archived = items
              .where((item) => item.archivedAt != null)
              .toList(growable: false);
          final visible = items
              .where((item) => item.archivedAt == null)
              .where(
                category == null || category == ChatCategory.all
                    ? (_) => true
                    : category.matches,
              )
              .toList(growable: false);
          final showArchived =
              category == ChatCategory.all && archived.isNotEmpty;
          if (visible.isEmpty && !showArchived) {
            final (title, body) =
                category?.emptyMessage(l10n) ?? (l10n.noSearchResults, null);
            return _ListNotice(
              icon: category == null
                  ? Icons.search_off_rounded
                  : Icons.chat_bubble_outline_rounded,
              title: title,
              body: body,
            );
          }
          final headerCount = showArchived ? 1 : 0;
          return RefreshIndicator(
            onRefresh: ref.read(chatRepositoryProvider).refreshConversations,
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
                    count: archived.length,
                    onTap: () => _openArchived(archived),
                  );
                }
                final item = visible[index - headerCount];
                return _ConversationTile(
                  conversation: item,
                  selected: widget.selectedConversationId == item.id,
                  onTap: () => widget.onSelected(item.id),
                );
              },
            ),
          );
        },
      );
    }

    final Widget body;
    if (searchOnly) {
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

    return ColoredBox(
      color: colors.surface,
      child: Column(
        children: [
          SizedBox(
            height: IslandAppBar.height,
            child: searchOnly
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
                                  Icon(shadcn.LucideIcons.search, size: 20),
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
                            icon: const Icon(shadcn.LucideIcons.x, size: 20),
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
                      child: Text(
                        l10n.chats,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    actions: [
                      if (widget.onUniversityServices case final openServices?)
                        ToolbarAction(
                          child: AppIconButton(
                            tooltip: l10n.universityServices,
                            onPressed: openServices,
                            icon: const Icon(Icons.account_balance_outlined),
                          ),
                        ),
                      ToolbarAction(
                        child: AppIconButton(
                          tooltip: l10n.searchChats,
                          onPressed: () => context.push('/home/search'),
                          icon: const Icon(shadcn.LucideIcons.search, size: 22),
                        ),
                      ),
                    ],
                  ),
          ),
          if (searchOnly)
            const shadcn.Divider()
          else
            _ChatCategoryBar(labels: l10n),
          if (canFindById)
            AppActionRow(
              leading: const Icon(Icons.alternate_email),
              title: Text(context.l10n.findById),
              onPressed: () => context.push(
                Uri(
                  path: '/home/find',
                  queryParameters: {'q': _searchController.text},
                ).toString(),
              ),
            ),
          if (initialization.hasError)
            shadcn.Alert(
              leading: const Icon(Icons.cloud_off_rounded),
              title: Text(context.l10n.syncError),
              content: shadcn.GhostButton(
                onPressed: () => ref.invalidate(chatInitializationProvider),
                child: Text(context.l10n.retry),
              ),
            ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _ChatCategoryBar extends StatelessWidget {
  const _ChatCategoryBar({required this.labels});

  final AppLocalizations labels;

  @override
  Widget build(BuildContext context) => AppSwipeTabs(
    tabs: [
      for (final category in ChatCategory.values)
        Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            Icon(category.icon, size: 18),
            Text(category.label(labels), maxLines: 1),
          ],
        ),
    ],
  );
}

class _ConversationTile extends ConsumerWidget {
  const _ConversationTile({
    required this.conversation,
    required this.selected,
    required this.onTap,
  });

  final ChatConversation conversation;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final isDm =
        conversation.type == ConversationType.dm &&
        !conversation.isSavedMessages;
    final isGroup = conversation.type == ConversationType.group;
    final isChannel = conversation.type == ConversationType.channel;
    final isAdmin =
        conversation.myRole == 'owner' || conversation.myRole == 'admin';
    final canDeleteChat =
        isDm ||
        ((isGroup || isChannel) &&
            conversation.myRole == 'owner' &&
            !conversation.isProfessorChannel);
    final canClearHistory =
        canDeleteChat || conversation.isSavedMessages || isAdmin;
    final canLeave =
        (isGroup || isChannel) &&
        !conversation.isProfessorChannel &&
        conversation.myRole != 'owner';
    final canArchive = !conversation.isSavedMessages;

    Future<void> showContextMenu(Offset position) async {
      final overlay =
          Overlay.of(context).context.findRenderObject()! as RenderBox;
      final result = await showMenu<String>(
        context: context,
        position: RelativeRect.fromRect(
          Rect.fromLTWH(position.dx, position.dy, 0, 0),
          Offset.zero & overlay.size,
        ),
        items: [
          if (canArchive && conversation.archivedAt == null)
            PopupMenuItem<String>(
              value: 'archive',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  const Icon(Icons.archive_outlined, size: 20),
                  Text(l10n.chatArchive),
                ],
              ),
            ),
          if (canArchive && conversation.archivedAt != null)
            PopupMenuItem<String>(
              value: 'unarchive',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  const Icon(Icons.unarchive_outlined, size: 20),
                  Text(l10n.chatUnarchive),
                ],
              ),
            ),
          if (canClearHistory)
            PopupMenuItem<String>(
              value: 'clear_history',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  const Icon(Icons.delete_sweep_outlined, size: 20),
                  Text(l10n.chatClearHistory),
                ],
              ),
            ),
          if (canDeleteChat)
            PopupMenuItem<String>(
              value: 'delete_chat',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: scheme.error,
                  ),
                  Text(
                    l10n.chatDeleteChat,
                    style: TextStyle(color: scheme.error),
                  ),
                ],
              ),
            ),
          if (canLeave)
            PopupMenuItem<String>(
              value: 'leave_chat',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  Icon(Icons.logout_outlined, size: 20, color: scheme.error),
                  Text(
                    l10n.chatLeaveChat,
                    style: TextStyle(color: scheme.error),
                  ),
                ],
              ),
            ),
        ],
      );

      if (result == null || !context.mounted) return;

      final repository = ref.read(chatRepositoryProvider);
      switch (result) {
        case 'archive':
          final confirmed = await _showConfirmation(
            context,
            l10n.chatArchiveConfirm,
          );
          if (confirmed) {
            await repository.archiveConversation(conversation.id, true);
          }
          break;
        case 'unarchive':
          final confirmed = await _showConfirmation(
            context,
            l10n.chatUnarchiveConfirm,
          );
          if (confirmed) {
            await repository.archiveConversation(conversation.id, false);
          }
          break;
        case 'clear_history':
          final confirmed = await _showConfirmation(
            context,
            l10n.chatClearHistoryConfirm,
          );
          if (confirmed) {
            await repository.clearHistory(conversation.id);
          }
          break;
        case 'delete_chat':
          final confirmed = await _showConfirmation(
            context,
            l10n.chatDeleteChatConfirm,
          );
          if (confirmed) {
            await repository.deleteConversation(conversation.id);
          }
          break;
        case 'leave_chat':
          final confirmed = await _showConfirmation(
            context,
            l10n.chatLeaveChatConfirm,
          );
          if (confirmed) {
            await repository.leaveConversation(conversation.id);
          }
          break;
      }
    }

    return GestureDetector(
      onLongPress: () {
        final box = context.findRenderObject();
        final anchor = box is RenderBox
            ? box.localToGlobal(box.size.center(Offset.zero))
            : Offset.zero;
        showContextMenu(anchor);
      },
      onSecondaryTapUp: (details) => showContextMenu(details.globalPosition),
      child: AppActionRow(
        selected: selected,
        showCheck: false,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        leading:
            conversation.type == ConversationType.dm &&
                conversation.peerId != null
            ? PresenceAvatar(
                userId: conversation.peerId!,
                id: conversation.avatarId,
                isOnline: conversation.peerIsOnline,
                radius: 27,
                fallback: CircleAvatar(
                  radius: 27,
                  backgroundColor: _avatarColor(conversation.id, scheme),
                  child: const Icon(Icons.person_rounded, color: Colors.white),
                ),
              )
            : ContactAvatar(
                id: conversation.avatarId,
                radius: 27,
                fallback: CircleAvatar(
                  radius: 27,
                  backgroundColor: _avatarColor(conversation.id, scheme),
                  child: Icon(switch (conversation.type) {
                    ConversationType.channel => Icons.campaign_rounded,
                    ConversationType.group => Icons.group_rounded,
                    ConversationType.dm => Icons.person_rounded,
                  }, color: Colors.white),
                ),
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
              Icon(Icons.verified_rounded, size: 17, color: scheme.primary),
            ],
            if (conversation.archivedAt != null) ...[
              const SizedBox(width: 4),
              Icon(Icons.archive_outlined, size: 17, color: scheme.outline),
            ],
          ],
        ),
        subtitle: Text(
          conversation.archivedAt != null
              ? l10n.chatArchived
              : chatPreview(l10n, conversation) ??
                    chatTypeLabel(l10n, conversation.type),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: SizedBox(
          width: 64,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (conversation.lastMessageAt != null)
                Text(
                  _relativeTime(context, conversation.lastMessageAt!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: conversation.unreadCount > 0
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 6),
              if (conversation.unreadCount > 0)
                Container(
                  constraints: const BoxConstraints(
                    minWidth: 22,
                    minHeight: 22,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    MaterialLocalizations.of(context)
                        .formatDecimal(conversation.unreadCount),
                    style: TextStyle(
                      color: scheme.onPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
        onPressed: onTap,
      ),
    );
  }

  Future<bool> _showConfirmation(BuildContext context, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(context.l10n.confirm),
        content: Text(message),
        actions: [
          shadcn.OutlineButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          shadcn.DestructiveButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.confirm),
          ),
        ],
      ),
    );
    return result == true;
  }
}

class _ArchivedRow extends StatelessWidget {
  const _ArchivedRow({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppActionRow(
      leading: Icon(Icons.archive_outlined, color: scheme.onSurfaceVariant),
      title: Text(
        context.l10n.chatArchived,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      trailing: Text(
        MaterialLocalizations.of(context).formatDecimal(count),
        style: TextStyle(color: scheme.onSurfaceVariant),
      ),
      onPressed: onTap,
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
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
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
  return MaterialLocalizations.of(context).formatShortDate(local);
}
