import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/chats/presentation/chat_list_pane.dart';
import 'package:university_messenger/features/chats/presentation/chat_screen.dart';
import 'package:university_messenger/features/chats/presentation/home_menu.dart';
import 'package:university_messenger/features/services/services_routes.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    this.selectedConversationId,
    this.initialMessageId,
    super.key,
  });

  final String? selectedConversationId;

  /// Message to scroll to when [selectedConversationId] opens.
  final String? initialMessageId;

  ChatCategory _initialCategory(WidgetRef ref) {
    if (selectedConversationId == null) return ChatCategory.personal;

    // The wide conversation route has its own inbox pane. Keep the
    // conversation just opened visible in its category there.
    final conversations = ref.read(conversationsProvider).valueOrNull;
    for (final conversation in conversations ?? const []) {
      if (conversation.id == selectedConversationId) {
        return ChatCategory.values.firstWhere(
          (category) => category.matches(conversation),
          orElse: () => ChatCategory.personal,
        );
      }
    }
    return ChatCategory.personal;
  }

  Widget? _createCommunityButton(
    BuildContext context,
    UserRole? role,
    ChatCategory category,
  ) {
    final canCreateGroup =
        role == UserRole.student && category == ChatCategory.personal;
    final canCreateChannel =
        role == UserRole.professor && category == ChatCategory.channels;
    if (selectedConversationId != null ||
        (!canCreateGroup && !canCreateChannel)) {
      return null;
    }

    // The shell adds its island to padding, while Scaffold already keeps the
    // FAB above the physical safe area in viewPadding.
    final islandClearance =
        (MediaQuery.paddingOf(context).bottom -
                MediaQuery.viewPaddingOf(context).bottom)
            .clamp(0.0, double.infinity);
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.only(bottom: islandClearance),
      child: AppIconButton(
        size: 56,
        style: const shadcn.ButtonStyle.primary(
          density: shadcn.ButtonDensity.icon,
        ),
        onPressed: () => context.push(
          canCreateGroup
              ? '/home/communities/create?kind=group'
              : '/home/communities/create?kind=channel',
        ),
        tooltip: canCreateGroup ? l10n.createGroup : l10n.createChannel,
        icon: const Icon(Icons.add_comment_outlined),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initialization = ref.watch(chatInitializationProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final selectedId = selectedConversationId;
    if (!isWide && selectedId != null) {
      return ChatScreen(
        conversationId: selectedId,
        initialMessageId: initialMessageId,
      );
    }

    final role = ref.watch(authControllerProvider).state.account?.role;
    final inbox = ChatListPane(
      selectedConversationId: selectedId,
      navigationMenu: const HomeMenu(),
      onUniversityServices:
          isWide && selectedId == null && role?.canUseUniversityServices == true
          ? () => context.push(ServiceRoutes.root)
          : null,
      onSelected: (id) {
        if (isWide) {
          context.go('/home/chat/$id');
        } else {
          context.push('/home/chat/$id');
        }
      },
    );
    final body = SafeArea(
      // Keep the list viewport behind the island; ListView uses the bottom
      // inset as scroll padding so the final row can clear it.
      bottom: isWide,
      child: isWide
          ? Row(
              children: [
                SizedBox(width: 390, child: inbox),
                const shadcn.VerticalDivider(),
                Expanded(
                  child: selectedId == null
                      ? _EmptySelection(
                          hasSyncError: initialization.hasError,
                          onRetry: () =>
                              ref.invalidate(chatInitializationProvider),
                        )
                      : ChatScreen(
                          conversationId: selectedId,
                          embedded: true,
                          initialMessageId: initialMessageId,
                        ),
                ),
              ],
            )
          : inbox,
    );

    return DefaultTabController(
      length: ChatCategory.values.length,
      initialIndex: _initialCategory(ref).index,
      animationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 240),
      child: Builder(
        builder: (context) {
          final tabs = DefaultTabController.of(context);
          return ListenableBuilder(
            listenable: tabs,
            child: body,
            builder: (context, child) => Scaffold(
              floatingActionButton: _createCommunityButton(
                context,
                role,
                ChatCategory.values[tabs.index],
              ),
              body: child,
            ),
          );
        },
      ),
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
                shadcn.GhostButton(
                  onPressed: onRetry,
                  leading: const Icon(Icons.refresh_rounded),
                  child: Text(context.l10n.retry),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
