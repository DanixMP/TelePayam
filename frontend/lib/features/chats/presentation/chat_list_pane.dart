import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/features/chats/chat_strings.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class ChatListPane extends ConsumerStatefulWidget {
  const ChatListPane({
    required this.onSelected,
    this.selectedConversationId,
    this.onMenu,
    this.searchOnly = false,
    this.match,
    this.emptyTitle,
    this.emptyBody,
    super.key,
  });

  final ValueChanged<String> onSelected;
  final String? selectedConversationId;
  final VoidCallback? onMenu;
  final bool searchOnly;
  final bool Function(ChatConversation)? match;
  final String? emptyTitle;
  final String? emptyBody;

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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = widget.searchOnly ? ref.watch(chatSearchProvider).trim() : '';
    final searching = query.isNotEmpty;
    final conversations = searching
        ? ref.watch(chatSearchResultsProvider)
        : widget.searchOnly
        ? null
        : ref.watch(conversationsProvider);
    final initialization = ref.watch(chatInitializationProvider);
    final account = ref.watch(authControllerProvider).state.account;
    void setSearchQuery(String value) {
      ref.read(chatSearchProvider.notifier).state = value;
    }

    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        children: [
          SizedBox(
            height: 72,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: widget.searchOnly
                  ? Center(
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
                          padding: const EdgeInsetsDirectional.only(start: 14),
                          features: [
                            const shadcn.InputLeadingFeature(
                              Icon(shadcn.LucideIcons.search, size: 20),
                            ),
                            shadcn.InputTrailingFeature(
                              Tooltip(
                                message: l10n.clearSearch,
                                child: SizedBox.square(
                                  dimension: 48,
                                  child: shadcn.IconButton.ghost(
                                    onPressed: () {
                                      _searchController.clear();
                                      setSearchQuery('');
                                    },
                                    icon: const Icon(
                                      shadcn.LucideIcons.x,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          onChanged: setSearchQuery,
                        ),
                      ),
                    )
                  : Row(
                      children: [
                        Tooltip(
                          message: l10n.chatNavigation,
                          child: SizedBox.square(
                            dimension: 48,
                            child: shadcn.IconButton.ghost(
                              onPressed: widget.onMenu,
                              icon: const Icon(
                                shadcn.LucideIcons.menu,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            l10n.chats,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Tooltip(
                          message: l10n.searchChats,
                          child: SizedBox.square(
                            dimension: 48,
                            child: shadcn.IconButton.ghost(
                              onPressed: () => context.push('/home/search'),
                              icon: const Icon(
                                shadcn.LucideIcons.search,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          Divider(
            height: 1,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          if (widget.searchOnly && account?.role.canChat == true)
            ListTile(
              leading: const Icon(Icons.alternate_email),
              title: Text(context.l10n.findById),
              onTap: () => context.push(
                Uri(
                  path: '/home/find',
                  queryParameters: {'q': _searchController.text},
                ).toString(),
              ),
            ),
          if (initialization.hasError)
            MaterialBanner(
              content: Text(context.l10n.syncError),
              leading: const Icon(Icons.cloud_off_rounded),
              actions: [
                TextButton(
                  onPressed: () => ref.invalidate(chatInitializationProvider),
                  child: Text(context.l10n.retry),
                ),
              ],
            ),
          Expanded(
            child: widget.searchOnly && !searching
                ? _ListNotice(
                    icon: Icons.search_rounded,
                    title: context.l10n.searchChats,
                  )
                : conversations!.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => _ListNotice(
                      icon: Icons.cloud_off_rounded,
                      title: context.l10n.syncError,
                    ),
                    data: (items) {
                      final list = items.where((item) {
                        return widget.match == null || widget.match!(item);
                      }).toList();
                      if (list.isEmpty) {
                        return _ListNotice(
                          icon: searching
                              ? Icons.search_off_rounded
                              : Icons.chat_bubble_outline_rounded,
                          title: searching
                              ? context.l10n.noSearchResults
                              : (widget.emptyTitle ?? context.l10n.noChats),
                          body: searching
                              ? null
                              : (widget.emptyBody ?? context.l10n.noChatsBody),
                        );
                      }
                      return RefreshIndicator(
                        onRefresh: ref
                            .read(chatRepositoryProvider)
                            .refreshConversations,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: list.length,
                          itemBuilder: (context, index) {
                            final item = list[index];
                            return _ConversationTile(
                              conversation: item,
                              selected:
                                  widget.selectedConversationId == item.id,
                              onTap: () => widget.onSelected(item.id),
                            );
                          },
                        ),
                      );
                    },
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
    required this.onTap,
  });

  final ChatConversation conversation;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      selected: selected,
      selectedTileColor: scheme.primaryContainer.withValues(alpha: 0.55),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      minVerticalPadding: 8,
      leading: conversation.type == ConversationType.dm &&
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
        ],
      ),
      subtitle: Text(
        chatPreview(l10n, conversation) ??
            chatTypeLabel(l10n, conversation.type),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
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
                constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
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
      onTap: onTap,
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

String _initials(String value) {
  final parts = value.trim().split(RegExp(r'\s+'));
  return parts
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0])
      .join();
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
