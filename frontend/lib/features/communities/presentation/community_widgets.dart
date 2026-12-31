import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/widgets/app_dialog.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

class CommunityContent extends StatelessWidget {
  const CommunityContent({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: child,
    ),
  );
}

class CommunityStateMessage extends StatelessWidget {
  const CommunityStateMessage({
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(32),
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
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              shadcn.SecondaryButton(
                onPressed: onAction,
                leading: const AppIcon(
                  Icons.refresh_rounded,
                  size: AppIconSize.md,
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class CommunityAvatar extends StatelessWidget {
  const CommunityAvatar({
    required this.conversation,
    this.radius = 24,
    this.openInViewer = false,
    super.key,
  });

  final CommunityConversation conversation;
  final double radius;
  final bool openInViewer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ContactAvatar(
      id: conversation.avatarId,
      radius: radius,
      openInViewer: openInViewer,
      fallback: CircleAvatar(
        radius: radius,
        backgroundColor: conversation.isProfessorChannel
            ? scheme.tertiaryContainer
            : scheme.primaryContainer,
        foregroundColor: conversation.isProfessorChannel
            ? scheme.onTertiaryContainer
            : scheme.onPrimaryContainer,
        child: AppIcon(
          conversation.isProfessorChannel
              ? Icons.school_rounded
              : conversation.type == CommunityType.group
              ? Icons.groups_rounded
              : Icons.campaign_rounded,
          size: AppIconSize.lg,
        ),
      ),
    );
  }
}

/// Small pill shown next to an owner or an administrator.
class CommunityRoleBadge extends StatelessWidget {
  const CommunityRoleBadge({required this.role, super.key});

  final CommunityMemberRole role;

  @override
  Widget build(BuildContext context) {
    if (role != CommunityMemberRole.owner &&
        role != CommunityMemberRole.admin) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final owner = role == CommunityMemberRole.owner;
    final color = owner ? scheme.primary : scheme.tertiary;
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Text(
          owner ? l10n.communityOwnerRole : l10n.communityAdminRole,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: color, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

String communityErrorText(BuildContext context, Object? error) {
  final l10n = context.l10n;
  final code = error is CommunityRequestException ? error.code : null;
  return switch (code) {
    'invalid_handle' => l10n.communityInvalidHandle,
    'handle_taken' => l10n.communityHandleTaken,
    'handle_required' => l10n.communityHandleRequired,
    'invalid_group_member' => l10n.communityInvalidGroupMember,
    'member_banned' => l10n.communityRejoinDenied,
    'conversation_not_found' => l10n.communityMissing,
    'invite_not_found' => l10n.communityInviteInvalid,
    'user_not_found' || 'handle_not_found' => l10n.communityUserMissing,
    'already_member' => l10n.communityAlreadyMember,
    'owner_cannot_leave' => l10n.communityOwnerCannotLeave,
    'member_not_found' => l10n.communityMemberMissing,
    'invalid_member_role' => l10n.communityInvalidMemberRole,
    'conversation_not_editable' ||
    'cannot_leave_dm' => l10n.communityDmUnavailable,
    _ => localizedApiError(l10n, code),
  };
}

String communityTitle(
  BuildContext context,
  CommunityConversation conversation,
) {
  if (conversation.title.isNotEmpty) return conversation.title;
  return conversation.handle ??
      (conversation.type == CommunityType.group
          ? context.l10n.group
          : context.l10n.channel);
}

String? communityDescription(
  BuildContext context,
  CommunityConversation conversation,
) {
  final name = conversation.officialDescriptionName;
  return name == null
      ? conversation.description
      : context.l10n.communityOfficialDescription(name);
}

Future<bool> confirmCommunityAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          shadcn.GhostButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          destructive
              ? shadcn.DestructiveButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(confirmLabel),
                )
              : shadcn.PrimaryButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(confirmLabel),
                ),
        ],
      ),
    ) ??
    false;

void showCommunityMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
