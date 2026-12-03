import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/features/admin/admin_screen.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/calls/calls_feature.dart';
import 'package:university_messenger/features/chats/presentation/chat_list_pane.dart';
import 'package:university_messenger/features/chats/presentation/chat_screen.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/features/settings/settings_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({this.selectedConversationId, super.key});

  final String? selectedConversationId;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _matchPersonal(ChatConversation conversation) =>
      conversation.type == ConversationType.dm &&
      !conversation.isSavedMessages;

  bool _matchGroups(ChatConversation conversation) =>
      conversation.type == ConversationType.group;

  bool _matchChannels(ChatConversation conversation) =>
      conversation.type == ConversationType.channel &&
      !conversation.isProfessorChannel;

  bool _matchAcademic(ChatConversation conversation) =>
      conversation.isProfessorChannel;

  bool Function(ChatConversation) _tabFilter() {
    return switch (_tabController.index) {
      0 => _matchPersonal,
      1 => _matchGroups,
      2 => _matchChannels,
      _ => _matchAcademic,
    };
  }

  ({String? title, String? body}) _tabEmptyData(BuildContext context) {
    final l10n = context.l10n;
    return switch (_tabController.index) {
      0 => (title: null, body: null),
      1 => (title: l10n.noGroups, body: l10n.noGroupsBody),
      2 => (title: l10n.noChannels, body: l10n.noChannelsBody),
      _ => (title: l10n.noAcademicChannels, body: l10n.noAcademicChannelsBody),
    };
  }

  IconData _tabIcon(int index, bool selected) {
    return switch (index) {
      0 => selected ? Icons.chat_bubble_rounded : Icons.chat_bubble_outline_rounded,
      1 => Icons.group_rounded,
      2 => Icons.campaign_rounded,
      _ => Icons.school_rounded,
    };
  }

  Widget _chatPane(BuildContext paneContext) {
    final l10n = context.l10n;
    final isWide = MediaQuery.sizeOf(paneContext).width >= 900;
    final empty = _tabEmptyData(paneContext);
    return Column(
      children: [
        TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.center,
          tabs: [
            Tab(
              icon: Icon(_tabIcon(0, _tabController.index == 0), size: 20),
              text: l10n.personalMessages,
            ),
            Tab(
              icon: Icon(_tabIcon(1, _tabController.index == 1), size: 20),
              text: l10n.groups,
            ),
            Tab(
              icon: Icon(_tabIcon(2, _tabController.index == 2), size: 20),
              text: l10n.channels,
            ),
            Tab(
              icon: Icon(_tabIcon(3, _tabController.index == 3), size: 20),
              text: l10n.academicChannels,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ChatListPane(
            selectedConversationId: widget.selectedConversationId,
            onMenu: () => Scaffold.of(paneContext).openDrawer(),
            onSelected: (id) {
              if (isWide) {
                context.go('/home/chat/$id');
              } else {
                context.push('/home/chat/$id');
              }
            },
            match: _tabFilter(),
            emptyTitle: empty.title,
            emptyBody: empty.body,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final initialization = ref.watch(chatInitializationProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;

    if (!isWide && widget.selectedConversationId != null) {
      return ChatScreen(conversationId: widget.selectedConversationId!);
    }

    final role = ref.watch(authControllerProvider).state.account?.role;
    final l10n = context.l10n;
    final isPersonal = _tabController.index == 0;
    final showFab = widget.selectedConversationId == null &&
        ((role == UserRole.student && isPersonal) ||
            (role == UserRole.professor && _tabController.index == 2));

    return Scaffold(
      drawer: _HomeDrawer(role: role),
      floatingActionButton: showFab
          ? FloatingActionButton(
              onPressed: () => context.push(
                role == UserRole.student
                    ? '/home/communities/create?kind=group'
                    : '/home/communities/create?kind=channel',
              ),
              tooltip: role == UserRole.student
                  ? l10n.createGroup
                  : l10n.createChannel,
              child: const Icon(Icons.add_comment_outlined),
            )
          : null,
      body: SafeArea(
        child: isWide
            ? Row(
                children: [
                  SizedBox(
                    width: 390,
                    child: Builder(
                      builder: (paneContext) => _chatPane(paneContext),
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                  Expanded(
                    child: widget.selectedConversationId == null
                        ? _EmptySelection(
                            hasSyncError: initialization.hasError,
                            onRetry: () =>
                                ref.invalidate(chatInitializationProvider),
                          )
                        : ChatScreen(
                            conversationId: widget.selectedConversationId!,
                            embedded: true,
                          ),
                  ),
                ],
              )
            : Builder(builder: (paneContext) => _chatPane(paneContext)),
      ),
    );
  }
}

class _HomeDrawer extends ConsumerWidget {
  const _HomeDrawer({required this.role});

  final UserRole? role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final account = ref.watch(authControllerProvider).state.account;

    void showProfilePhoto() {
      Navigator.pop(context);
      if (account?.avatarId == null) {
        showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.profilePhoto),
            content: Text(l10n.noProfilePhoto),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(l10n.close),
              ),
            ],
          ),
        );
        return;
      }

      showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: MediaThumbnail(
                    account!.avatarId!,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: IconButton.filledTonal(
                  onPressed: () => Navigator.pop(dialogContext),
                  tooltip: l10n.close,
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      );
    }

    void open(String location) {
      Navigator.pop(context);
      context.push(location);
    }

    Future<void> openSavedMessages() async {
      final accountId = account?.id;
      if (accountId == null) return;
      final router = GoRouter.of(context);
      final messenger = ScaffoldMessenger.of(context);
      final repository = ref.read(chatRepositoryProvider);
      final isWide = MediaQuery.sizeOf(context).width >= 900;
      Navigator.pop(context);
      try {
        final id = await repository.openDm(accountId);
        if (isWide) {
          router.go('/home/chat/$id');
        } else {
          router.push('/home/chat/$id');
        }
      } catch (error) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              localizedApiError(l10n, apiErrorCode(error) ?? 'request_failed'),
            ),
          ),
        );
      }
    }

    return NavigationDrawer(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Material(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: showProfilePhoto,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    ContactAvatar(
                      id: account?.avatarId,
                      radius: 30,
                      fallback: CircleAvatar(
                        radius: 30,
                        backgroundColor:
                            Theme.of(context).colorScheme.primaryContainer,
                        child: const Icon(
                          Icons.person_outline_rounded,
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account?.displayName.isNotEmpty == true
                                ? account!.displayName
                                : l10n.myProfile,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.profilePhoto,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.open_in_full_rounded, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.chat_bubble_outline_rounded),
          title: Text(context.l10n.chats),
          onTap: () {
            Navigator.pop(context);
            context.go('/home');
          },
        ),
        if (role?.canChat == true)
          ListTile(
            leading: const Icon(Icons.bookmark_outline),
            title: Text(l10n.savedMessages),
            onTap: openSavedMessages,
          ),
        if (role?.canChat == true)
          ListTile(
            leading: const Icon(Icons.alternate_email),
            title: Text(context.l10n.findById),
            onTap: () => open('/home/find'),
          ),
        ListTile(
          leading: const Icon(Icons.explore_outlined),
          title: Text(l10n.discoverCommunities),
          onTap: () => open('/home/communities'),
        ),
        if (role == UserRole.student || role == UserRole.professor)
          ListTile(
            leading: const Icon(Icons.add_box_outlined),
            title: Text(
              role == UserRole.student
                  ? l10n.createGroupOrChannel
                  : l10n.createChannel,
            ),
            onTap: () => open('/home/communities/create'),
          ),
        if (role == UserRole.student || role == UserRole.staff)
          ListTile(
            leading: const Icon(Icons.account_balance_outlined),
            title: Text(l10n.universityServices),
            onTap: () => open('/home/services'),
          ),
        ListTile(
          leading: const Icon(Icons.flag_outlined),
          title: Text(l10n.reportMyReportsTitle),
          onTap: () => open('/home/reports'),
        ),
        if (role?.isAdmin == true)
          ListTile(
            leading: const Icon(Icons.admin_panel_settings_outlined),
            title: Text(context.l10n.adminPanel),
            onTap: () => open(AdminScreen.path),
          ),
        if (role == UserRole.moderator)
          ListTile(
            leading: const Icon(Icons.policy_outlined),
            title: Text(l10n.reportModerationQueue),
            onTap: () => open('/home/moderation'),
          ),
        ListTile(
          leading: const Icon(Icons.call_outlined),
          title: Text(l10n.callHistory),
          onTap: () => open(CallRoutes.history),
        ),
        ListTile(
          leading: const Icon(Icons.settings_outlined),
          title: Text(l10n.settings),
          onTap: () => open(SettingsScreen.path),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout_rounded),
          title: Text(l10n.logout),
          onTap: () {
            Navigator.pop(context);
            ref.read(authControllerProvider).logout();
          },
        ),
      ],
    );
  }
}

class _EmptySelection extends StatelessWidget {
  const _EmptySelection({required this.hasSyncError, required this.onRetry});

  final bool hasSyncError;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hasSyncError ? Icons.cloud_off_rounded : Icons.forum_outlined,
                size: 62,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 20),
              Text(
                hasSyncError
                    ? context.l10n.syncError
                    : context.l10n.selectConversation,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (hasSyncError) ...[
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(context.l10n.retry),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
