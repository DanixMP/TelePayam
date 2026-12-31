import 'package:university_messenger/core/widgets/list_skeleton.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/config/app_config.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/chats/chat_strings.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/features/communities/presentation/community_edit_screen.dart';
import 'package:university_messenger/features/communities/presentation/community_members_screen.dart';
import 'package:university_messenger/features/communities/presentation/community_strings.dart';
import 'package:university_messenger/features/communities/presentation/community_widgets.dart';
import 'package:university_messenger/features/people/shared_media_api.dart';
import 'package:university_messenger/features/people/shared_media_screen.dart';
import 'package:university_messenger/features/reports/reports.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

/// How many members the info page lists before pointing to the full list.
const _inlineMemberLimit = 30;

class CommunityInfoScreen extends ConsumerStatefulWidget {
  const CommunityInfoScreen({
    required this.conversationId,
    this.initialConversation,
    this.onOpenConversation,
    super.key,
  });

  final String conversationId;
  final CommunityConversation? initialConversation;
  final ValueChanged<String>? onOpenConversation;

  @override
  ConsumerState<CommunityInfoScreen> createState() =>
      _CommunityInfoScreenState();
}

enum _MoreAction { report, leave }

class _CommunityInfoScreenState extends ConsumerState<CommunityInfoScreen> {
  CommunityConversation? _conversation;
  List<CommunityMember>? _members;
  Object? _error;
  var _loading = false;
  var _mutating = false;

  @override
  void initState() {
    super.initState();
    _conversation = widget.initialConversation;
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(communityApiProvider);
      final conversation = await api.getConversation(widget.conversationId);
      if (mounted) setState(() => _conversation = conversation);
      ref.invalidate(sharedMediaSummaryProvider(widget.conversationId));
      if (conversation.isMember) {
        await _loadMembers();
      } else if (mounted) {
        setState(() => _members = null);
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMembers() async {
    try {
      final members = await ref
          .read(communityApiProvider)
          .listMembers(widget.conversationId);
      if (mounted) setState(() => _members = members);
    } catch (_) {
      // The roster is secondary; the rest of the page stays usable without it.
    }
  }

  Future<void> _join() async {
    setState(() => _mutating = true);
    try {
      final conversation = await ref
          .read(communityApiProvider)
          .join(widget.conversationId);
      await ref.read(chatRepositoryProvider).refreshConversations();
      if (!mounted) return;
      setState(() => _conversation = conversation);
      showCommunityMessage(
        context,
        context.l10n.communityJoined(communityTitle(context, conversation)),
      );
      unawaited(_load());
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  Future<void> _leave() async {
    final conversation = _conversation!;
    final confirmed = await confirmCommunityAction(
      context,
      title: context.l10n.communityLeaveTitle(
        communityTitle(context, conversation),
      ),
      body: context.l10n.communityLeaveBody,
      confirmLabel: context.l10n.leave,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _mutating = true);
    try {
      await ref.read(communityApiProvider).leave(conversation.id);
      await ref.read(chatRepositoryProvider).refreshConversations();
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  void _report() {
    final conversation = _conversation!;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => SubmitReportScreen(
            target: ReportTargetContext(
              type: conversation.type == CommunityType.group
                  ? ReportTargetType.group
                  : ReportTargetType.channel,
              targetId: conversation.id,
              conversationId: conversation.id,
              label: communityTitle(context, conversation),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openMore() async {
    final conversation = _conversation!;
    final l10n = context.l10n;
    final action = await showModalBottomSheet<_MoreAction>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppActionRow(
              leading: const AppIcon(Icons.flag_outlined),
              title: Text(l10n.communityReport),
              onPressed: () => Navigator.pop(sheetContext, _MoreAction.report),
            ),
            if (conversation.canManage && !conversation.isOwner)
              AppActionRow(
                leading: AppIcon(
                  Icons.logout_rounded,
                  color: Theme.of(sheetContext).colorScheme.error,
                ),
                title: Text(
                  l10n.communityLeave,
                  style: TextStyle(
                    color: Theme.of(sheetContext).colorScheme.error,
                  ),
                ),
                onPressed: () => Navigator.pop(sheetContext, _MoreAction.leave),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _MoreAction.report:
        _report();
      case _MoreAction.leave:
        await _leave();
    }
  }

  Future<void> _openEdit() async {
    final result = await Navigator.of(context).push<CommunityEditResult>(
      MaterialPageRoute<CommunityEditResult>(
        builder: (_) => CommunityEditScreen(conversation: _conversation!),
      ),
    );
    if (!mounted) return;
    if (result?.deleted ?? false) {
      Navigator.pop(context, true);
      return;
    }
    if (result != null) setState(() => _conversation = result.conversation);
    unawaited(_load());
  }

  Future<void> _openMembers({bool promptToAdd = false}) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CommunityMembersScreen(
          conversation: _conversation!,
          promptToAdd: promptToAdd,
        ),
      ),
    );
    if (mounted) unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final conversation = _conversation;
    return Scaffold(
      appBar: IslandAppBar(
        title: Text(l10n.communityInfo),
        actions: [
          AppIconButton(
            tooltip: l10n.refresh,
            onPressed: _loading ? null : _load,
            icon: const AppIcon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: conversation == null
          ? _buildMissingContent()
          : CommunityContent(
              child: Stack(
                children: [
                  RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        12,
                        16,
                        36,
                      ),
                      children: [
                        _CommunityHeader(conversation: conversation),
                        if (conversation.underReview) ...[
                          const SizedBox(height: 16),
                          shadcn.Alert.destructive(
                            leading: const AppIcon(
                              Icons.policy_rounded,
                              size: AppIconSize.md,
                            ),
                            title: Text(l10n.communityUnderReview),
                            content: Text(l10n.communityUnderReviewBody),
                          ),
                        ],
                        const SizedBox(height: 16),
                        _buildActions(conversation),
                        ..._buildSections(conversation),
                      ],
                    ),
                  ),
                  if (_loading || _mutating)
                    const Align(
                      alignment: AlignmentDirectional.topCenter,
                      child: shadcn.LinearProgressIndicator(minHeight: 2),
                    ),
                ],
              ),
            ),
    );
  }

  List<Widget> _buildSections(CommunityConversation conversation) {
    final description = communityDescription(context, conversation);
    final hasDescription = description != null && description.isNotEmpty;
    final handle = conversation.handle;
    final members = _members;
    return [
      if (handle != null || hasDescription) ...[
        const SizedBox(height: 16),
        _InfoCard(
          handle: handle,
          description: hasDescription ? description : null,
        ),
      ],
      if (conversation.isMember && !AppConfig.demoMode) ...[
        const SizedBox(height: 16),
        _CommunitySharedMedia(conversationId: conversation.id),
      ],
      if (conversation.isMember && members != null && members.isNotEmpty) ...[
        const SizedBox(height: 16),
        _MembersSection(
          conversation: conversation,
          members: members,
          onOpenAll: _openMembers,
          onAdd: conversation.canManage
              ? () => _openMembers(promptToAdd: true)
              : null,
        ),
      ],
    ];
  }

  Widget _buildMissingContent() {
    if (_loading) {
      return const ListSkeleton();
    }
    return CommunityStateMessage(
      icon: Icons.cloud_off_rounded,
      title: context.l10n.communityLoadOneError,
      body: communityErrorText(context, _error),
      actionLabel: context.l10n.tryAgain,
      onAction: _load,
    );
  }

  Widget _buildActions(CommunityConversation conversation) {
    final l10n = context.l10n;
    if (!conversation.isMember) {
      final accountRole = ref.watch(authControllerProvider).state.account?.role;
      final canJoin =
          conversation.type == CommunityType.channel ||
          accountRole == UserRole.student;
      return shadcn.PrimaryButton(
        onPressed: canJoin && !_mutating ? _join : null,
        leading: const AppIcon(Icons.login_rounded, size: AppIconSize.md),
        child: Text(
          canJoin ? l10n.communityJoinAction : l10n.communityCannotJoin,
        ),
      );
    }
    final open = widget.onOpenConversation;
    final busy = _mutating;
    return Row(
      spacing: 10,
      children: [
        if (open != null)
          Expanded(
            child: _ActionTile(
              icon: Icons.forum_outlined,
              label: l10n.message,
              onPressed: busy ? null : () => open(conversation.id),
            ),
          ),
        Expanded(
          child: conversation.canManage
              ? _ActionTile(
                  icon: Icons.tune_rounded,
                  label: l10n.manage,
                  onPressed: busy ? null : _openEdit,
                )
              : _ActionTile(
                  icon: Icons.logout_rounded,
                  label: l10n.leave,
                  destructive: true,
                  onPressed: busy ? null : _leave,
                ),
        ),
        Expanded(
          child: _ActionTile(
            icon: Icons.more_horiz_rounded,
            label: l10n.communityMore,
            onPressed: busy ? null : _openMore,
          ),
        ),
      ],
    );
  }
}

/// Square-ish quick action under the header (Manage, Leave, More...).
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = destructive ? scheme.error : scheme.onSurface;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      enabled: onPressed != null,
      child: Material(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.surface),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Opacity(
              opacity: onPressed == null ? 0.5 : 1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(icon, size: AppIconSize.lg, color: color),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Link (username) and description, each with its label underneath.
class _InfoCard extends StatelessWidget {
  const _InfoCard({this.handle, this.description});

  final String? handle;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final labelStyle = theme.textTheme.bodyMedium?.copyWith(color: muted);
    return shadcn.Card(
      padding: const EdgeInsets.all(4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (handle != null)
            AppActionRow(
              title: Text(
                '@$handle',
                textDirection: TextDirection.ltr,
                style: TextStyle(color: theme.colorScheme.primary),
              ),
              subtitle: Text(l10n.communityLink, style: labelStyle),
              trailing: AppIcon(
                Icons.copy_rounded,
                size: AppIconSize.md,
                color: muted,
              ),
              onPressed: () => copyToClipboard(context, '@$handle'),
            ),
          if (handle != null && description != null) const shadcn.Divider(),
          if (description != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: AppItemRow(
                title: SelectableText(description!),
                subtitle: Text(
                  l10n.communityDescriptionLabel,
                  style: labelStyle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Photo, video, file, music, link and GIF counts of a group or channel; each
/// row opens the same gallery a personal chat profile opens.
class _CommunitySharedMedia extends ConsumerWidget {
  const _CommunitySharedMedia({required this.conversationId});

  final String conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return ref
        .watch(sharedMediaSummaryProvider(conversationId))
        .when(
          loading: () => const SizedBox.shrink(),
          error: (_, _) => shadcn.Card(
            padding: const EdgeInsets.all(4),
            child: AppActionRow(
              leading: AppIcon(Icons.refresh, color: muted),
              title: Text(l10n.sharedMediaLoadError),
              subtitle: Text(l10n.retry),
              onPressed: () =>
                  ref.invalidate(sharedMediaSummaryProvider(conversationId)),
            ),
          ),
          data: (data) {
            final kinds = data.available;
            if (kinds.isEmpty) return const SizedBox.shrink();
            return shadcn.Card(
              padding: const EdgeInsets.all(4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final kind in kinds)
                    AppActionRow(
                      leading: AppIcon(
                        kind.icon,
                        size: AppIconSize.md,
                        color: muted,
                      ),
                      title: Text(kind.countLabel(l10n, data.countOf(kind))),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SharedMediaScreen(
                            conversationId: conversationId,
                            initialKind: kind,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
  }
}

/// "3 MEMBERS" header with an add button, followed by the roster.
class _MembersSection extends StatelessWidget {
  const _MembersSection({
    required this.conversation,
    required this.members,
    required this.onOpenAll,
    required this.onAdd,
  });

  final CommunityConversation conversation;
  final List<CommunityMember> members;
  final VoidCallback onOpenAll;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final shown = members.take(_inlineMemberLimit).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        shadcn.Card(
          padding: const EdgeInsets.all(4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppActionRow(
                leading: AppIcon(
                  Icons.people_outline_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                title: Text(
                  l10n.communityMembersHeader(members.length),
                  style: theme.textTheme.titleSmall,
                ),
                trailing: onAdd == null
                    ? null
                    : AppIconButton(
                        tooltip: l10n.communityAddMember,
                        onPressed: onAdd,
                        icon: const AppIcon(Icons.person_add_alt_1_rounded),
                      ),
                onPressed: onOpenAll,
              ),
              for (final member in shown) _MemberTile(member: member),
              if (members.length > shown.length)
                AppActionRow(
                  leading: AppIcon(
                    Icons.expand_more_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  title: Text(
                    l10n.communityMembersTitle(conversation.type),
                    style: TextStyle(color: theme.colorScheme.primary),
                  ),
                  onPressed: onOpenAll,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member});

  final CommunityMember member;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final user = member.user;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: AppItemRow(
        leading: PresenceAvatar(
          userId: user.id,
          id: user.avatarId,
          isOnline: user.isOnline,
          fallback: CircleAvatar(
            child: Text(user.displayName.characters.first.toUpperCase()),
          ),
        ),
        title: Text(
          user.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          chatPresenceLabel(
            l10n,
            isOnline: user.isOnline,
            lastSeen: user.lastSeen,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: user.isOnline ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
        trailing: CommunityRoleBadge(role: member.role),
      ),
    );
  }
}

class _CommunityHeader extends StatelessWidget {
  const _CommunityHeader({required this.conversation});

  final CommunityConversation conversation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            scheme.primaryContainer.withValues(alpha: 0.6),
            scheme.primaryContainer.withValues(alpha: 0),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
        child: Column(
          children: [
            CommunityAvatar(
              conversation: conversation,
              radius: 46,
              openInViewer: true,
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    communityTitle(context, conversation),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (conversation.isProfessorChannel) ...[
                  const SizedBox(width: 6),
                  const AppIcon(Icons.verified_rounded, size: AppIconSize.sm),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.membersCount(conversation.memberCount),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
