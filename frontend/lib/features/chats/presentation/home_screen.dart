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
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    this.selectedConversationId,
    this.initialMessageId,
    this.initialCategory,
    super.key,
  });

  final String? selectedConversationId;

  /// Message to scroll to when [selectedConversationId] opens.
  final String? initialMessageId;

  /// The inbox tab to keep selected when opening a chat in split view.
  final ChatCategory? initialCategory;

  ChatCategory _categoryForSelectedConversation(WidgetRef ref) {
    if (selectedConversationId == null) return ChatCategory.all;

    // For a conversation opened outside the inbox, start in its category.
    final conversations = ref.read(conversationsProvider).valueOrNull;
    for (final conversation in conversations ?? const []) {
      if (conversation.id == selectedConversationId) {
        return ChatCategory.values.firstWhere(
          (category) =>
              category != ChatCategory.all && category.matches(conversation),
          orElse: () => ChatCategory.all,
        );
      }
    }
    return ChatCategory.all;
  }

  Widget? _createCommunityButton(
    BuildContext context,
    UserRole? role,
    ChatCategory category,
  ) {
    final canCreateGroup =
        role == UserRole.student &&
        (category == ChatCategory.all || category == ChatCategory.personal);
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
          shape: shadcn.ButtonShape.circle,
          density: shadcn.ButtonDensity.icon,
        ),
        onPressed: () => context.push(
          canCreateGroup
              ? '/home/communities/create?kind=group'
              : '/home/communities/create?kind=channel',
        ),
        tooltip: canCreateGroup ? l10n.createGroup : l10n.createChannel,
        icon: const AppIcon(Icons.add_comment_outlined),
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
    final showServices =
        isWide && selectedId == null && role?.canUseUniversityServices == true;
    final inbox = Builder(
      builder: (context) => ChatListPane(
        selectedConversationId: selectedId,
        navigationMenu: const HomeMenu(),
        onUniversityServices: showServices
            ? () => context.push(ServiceRoutes.root)
            : null,
        onSelected: (id) {
          if (isWide) {
            final tabs = DefaultTabController.of(context);
            context.go(
              '/home/chat/$id',
              extra: ChatCategory.values[tabs.index].name,
            );
          } else {
            context.push('/home/chat/$id');
          }
        },
      ),
    );
    final body = SafeArea(
      // Keep the list viewport behind the island; ListView uses the bottom
      // inset as scroll padding so the final row can clear it.
      bottom: isWide,
      child: isWide
          ? _ResizableSplit(
              list: inbox,
              detail: selectedId == null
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
            )
          : inbox,
    );

    return DefaultTabController(
      length: ChatCategory.values.length,
      initialIndex:
          (initialCategory ?? _categoryForSelectedConversation(ref)).index,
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

/// Wide layout whose chat list can be resized by dragging the divider.
class _ResizableSplit extends StatefulWidget {
  const _ResizableSplit({required this.list, required this.detail});

  final Widget list;
  final Widget detail;

  @override
  State<_ResizableSplit> createState() => _ResizableSplitState();
}

class _ResizableSplitState extends State<_ResizableSplit> {
  double _width = 390;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Row(
      children: [
        SizedBox(width: _width, child: widget.list),
        MouseRegion(
          cursor: SystemMouseCursors.resizeColumn,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (details) => setState(() {
              final delta = rtl ? -details.delta.dx : details.delta.dx;
              _width = (_width + delta).clamp(300.0, 480.0);
            }),
            child: const SizedBox(
              width: 8,
              height: double.infinity,
              child: Center(child: VerticalDivider(width: 1, thickness: 1)),
            ),
          ),
        ),
        Expanded(child: widget.detail),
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
              AppIcon(
                hasSyncError ? Icons.cloud_off_rounded : Icons.forum_outlined,
                size: AppIconSize.display,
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
                  leading: const AppIcon(
                    Icons.refresh_rounded,
                    size: AppIconSize.md,
                  ),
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
