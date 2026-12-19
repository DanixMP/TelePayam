import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/app_dialog.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

/// Mirrors the server cap on pinned chats per member.
const maxPinnedChats = 5;

/// What the signed-in member may do with a chat from the inbox.
extension ChatManagementRules on ChatConversation {
  bool get _isPlainDm => type == ConversationType.dm && !isSavedMessages;

  bool get _isCommunity =>
      type == ConversationType.group || type == ConversationType.channel;

  /// Archived chats leave the pinned block, so they cannot be pinned.
  bool get canPin => !isArchived;

  bool get canArchive => !isSavedMessages;

  bool get canDelete =>
      _isPlainDm || (_isCommunity && myRole == 'owner' && !isProfessorChannel);

  bool get canLeave => _isCommunity && !isProfessorChannel && myRole != 'owner';

  bool get canClearHistory =>
      canDelete || isSavedMessages || myRole == 'owner' || myRole == 'admin';
}

/// Runs inbox chat actions: confirmation, request, feedback and undo.
///
/// Create one per action from a mounted widget. Everything that must outlive
/// an `await` (repository, messenger, strings) is captured before the first one.
class ChatManagement {
  ChatManagement({required this.context, required this.ref, this.onRemoved});

  final BuildContext context;
  final WidgetRef ref;

  /// Called with the ids of chats that no longer exist for this member.
  final void Function(Set<String> ids)? onRemoved;

  Future<void> togglePin(List<ChatConversation> chats) async {
    final repository = ref.read(chatRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final limit = MaterialLocalizations.of(context)
        .formatDecimal(maxPinnedChats);
    final pinnable = chats.where((chat) => chat.canPin).toList();
    if (pinnable.isEmpty) return;
    final unpin = pinnable.every((chat) => chat.isPinned);
    final targets = unpin
        ? pinnable
        : pinnable.where((chat) => !chat.isPinned).toList();
    if (!unpin) {
      final pinned =
          ref
              .read(conversationsProvider)
              .valueOrNull
              ?.where((chat) => chat.isPinned)
              .length ??
          0;
      if (pinned + targets.length > maxPinnedChats) {
        _notify(messenger, l10n.chatPinLimit(limit));
        return;
      }
    }
    await _guard(messenger, l10n, limit, () async {
      for (final chat in targets) {
        await repository.pinConversation(chat.id, !unpin);
      }
    });
  }

  Future<void> setArchived(List<ChatConversation> chats, bool archive) async {
    final repository = ref.read(chatRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final limit = MaterialLocalizations.of(context)
        .formatDecimal(maxPinnedChats);
    final targets = chats
        .where(
          (chat) =>
              archive ? chat.canArchive && !chat.isArchived : chat.isArchived,
        )
        .map((chat) => chat.id)
        .toList(growable: false);
    if (targets.isEmpty) return;
    Future<void> apply(bool value) async {
      for (final id in targets) {
        await repository.archiveConversation(id, value);
      }
    }

    final done = await _guard(messenger, l10n, limit, () => apply(archive));
    if (!done) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            archive ? l10n.chatArchiveDone : l10n.chatUnarchiveDone,
          ),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => unawaited(
              _guard(messenger, l10n, limit, () => apply(!archive)),
            ),
          ),
        ),
      );
  }

  Future<void> delete(List<ChatConversation> chats) async {
    final repository = ref.read(chatRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final digits = MaterialLocalizations.of(context);
    final targets = chats.where((chat) => chat.canDelete).toList();
    if (targets.isEmpty) return;
    final single = targets.length == 1;
    final confirmed = await _confirm(
      title: single
          ? l10n.chatDeleteChat
          : l10n.chatDeleteManyTitle(digits.formatDecimal(targets.length)),
      message: !single
          ? l10n.chatDeleteManyConfirm
          : targets.first.type == ConversationType.dm
          ? l10n.chatDeleteDmConfirm
          : l10n.chatDeleteCommunityConfirm,
      confirmLabel: l10n.delete,
    );
    if (!confirmed) return;
    final removed = <String>{};
    await _guard(
      messenger,
      l10n,
      digits.formatDecimal(maxPinnedChats),
      () async {
        for (final chat in targets) {
          await repository.deleteConversation(chat.id);
          removed.add(chat.id);
        }
      },
    );
    if (removed.isNotEmpty) onRemoved?.call(removed);
  }

  Future<void> clearHistory(ChatConversation chat) async {
    final repository = ref.read(chatRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    if (!chat.canClearHistory) return;
    final confirmed = await _confirm(
      title: l10n.chatClearHistory,
      message: l10n.chatClearHistoryConfirm,
      confirmLabel: l10n.chatClearHistory,
    );
    if (!confirmed) return;
    await _guard(
      messenger,
      l10n,
      '$maxPinnedChats',
      () => repository.clearHistory(chat.id),
    );
  }

  Future<void> leave(ChatConversation chat) async {
    final repository = ref.read(chatRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    if (!chat.canLeave) return;
    final confirmed = await _confirm(
      title: l10n.chatLeaveChat,
      message: l10n.chatLeaveChatConfirm,
      confirmLabel: l10n.chatLeaveChat,
    );
    if (!confirmed) return;
    final left = await _guard(
      messenger,
      l10n,
      '$maxPinnedChats',
      () => repository.leaveConversation(chat.id),
    );
    if (left) onRemoved?.call({chat.id});
  }

  void _notify(ScaffoldMessengerState messenger, String text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  /// Returns whether [action] succeeded; failures are reported to the person
  /// instead of escaping as unhandled errors.
  Future<bool> _guard(
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
    String pinLimit,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      return true;
    } catch (error) {
      _notify(
        messenger,
        apiErrorCode(error) == 'pin_limit_reached'
            ? l10n.chatPinLimit(pinLimit)
            : l10n.chatActionFailed,
      );
      return false;
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    if (!context.mounted) return false;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          shadcn.OutlineButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.l10n.cancel),
          ),
          shadcn.DestructiveButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result == true;
  }
}
