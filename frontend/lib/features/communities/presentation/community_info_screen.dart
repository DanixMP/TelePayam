import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/config/app_config.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/features/communities/presentation/community_edit_screen.dart';
import 'package:university_messenger/features/communities/presentation/community_invites_screen.dart';
import 'package:university_messenger/features/communities/presentation/community_members_screen.dart';
import 'package:university_messenger/features/communities/presentation/community_widgets.dart';
import 'package:university_messenger/features/people/shared_media_api.dart';
import 'package:university_messenger/features/people/shared_media_screen.dart';
import 'package:university_messenger/features/reports/reports.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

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

class _CommunityInfoScreenState extends ConsumerState<CommunityInfoScreen> {
  CommunityConversation? _conversation;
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
      final conversation = await ref
          .read(communityApiProvider)
          .getConversation(widget.conversationId);
      if (mounted) setState(() => _conversation = conversation);
      ref.invalidate(sharedMediaSummaryProvider(widget.conversationId));
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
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

  Future<void> _delete() async {
    final conversation = _conversation!;
    final confirmed = await confirmCommunityAction(
      context,
      title: context.l10n.communityDeleteTitle(
        communityTitle(context, conversation),
      ),
      body: context.l10n.communityDeleteBody,
      confirmLabel: context.l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _mutating = true);
    try {
      await ref.read(communityApiProvider).delete(conversation.id);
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

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<CommunityConversation>(
      MaterialPageRoute<CommunityConversation>(
        builder: (_) => CommunityEditScreen(conversation: _conversation!),
      ),
    );
    if (updated != null && mounted) setState(() => _conversation = updated);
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
            icon: const Icon(Icons.refresh_rounded),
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
                        20,
                        16,
                        36,
                      ),
                      children: [
                        _CommunityHeader(conversation: conversation),
                        if (conversation.underReview) ...[
                          const SizedBox(height: 16),
                          shadcn.Alert.destructive(
                            leading: const Icon(Icons.policy_rounded),
                            title: Text(l10n.communityUnderReview),
                            content: Text(l10n.communityUnderReviewBody),
                          ),
                        ],
                        const SizedBox(height: 24),
                        _primaryAction(conversation),
                        const SizedBox(height: 24),
                        Text(
                          l10n.about,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        shadcn.Card(
                          padding: const EdgeInsets.all(4),
                          child: Column(
                            children: [
                              AppActionRow(
                                leading: const Icon(
                                  Icons.people_outline_rounded,
                                ),
                                title: Text(l10n.members),
                                subtitle: Text(
                                  MaterialLocalizations.of(context)
                                      .formatDecimal(conversation.memberCount),
                                ),
                                onPressed: conversation.isMember
                                    ? () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              CommunityMembersScreen(
                                                conversation: conversation,
                                              ),
                                        ),
                                      )
                                    : null,
                              ),
                              for (final (icon, label, value) in [
                                (
                                  conversation.visibility ==
                                          CommunityVisibility.public
                                      ? Icons.public_rounded
                                      : Icons.lock_outline_rounded,
                                  l10n.visibility,
                                  Text(
                                    conversation.visibility ==
                                            CommunityVisibility.public
                                        ? l10n.publicVisibility
                                        : l10n.privateVisibility,
                                  ),
                                ),
                                if (conversation.handle case final handle?)
                                  (
                                    Icons.alternate_email_rounded,
                                    l10n.username,
                                    Text(
                                      '@$handle',
                                      textDirection: TextDirection.ltr,
                                    ),
                                  ),
                                (
                                  Icons.calendar_today_rounded,
                                  l10n.created,
                                  Text(
                                    MaterialLocalizations.of(context)
                                        .formatMediumDate(
                                          conversation.createdAt.toLocal(),
                                        ),
                                  ),
                                ),
                              ]) ...[
                                const shadcn.Divider(),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: AppItemRow(
                                    leading: Icon(icon),
                                    title: Text(label),
                                    subtitle: value,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (conversation.isMember && !AppConfig.demoMode) ...[
                          const SizedBox(height: 24),
                          _CommunitySharedMedia(
                            conversationId: conversation.id,
                          ),
                        ],
                        if (conversation.canManage) ...[
                          const SizedBox(height: 24),
                          Text(
                            l10n.manage,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          shadcn.Card(
                            padding: const EdgeInsets.all(4),
                            child: Column(
                              children: [
                                AppActionRow(
                                  leading: const Icon(Icons.edit_outlined),
                                  title: Text(l10n.communityDetailsAndSettings),
                                  trailing: const Icon(
                                    Icons.navigate_next_rounded,
                                  ),
                                  onPressed: _openEdit,
                                ),
                                const shadcn.Divider(),
                                AppActionRow(
                                  leading: const Icon(Icons.link_rounded),
                                  title: Text(l10n.communityInviteLinks),
                                  trailing: const Icon(
                                    Icons.navigate_next_rounded,
                                  ),
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => CommunityInvitesScreen(
                                        conversationId: conversation.id,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (conversation.isMember) ...[
                          const SizedBox(height: 24),
                          shadcn.OutlineButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => SubmitReportScreen(
                                  target: ReportTargetContext(
                                    type:
                                        conversation.type == CommunityType.group
                                        ? ReportTargetType.group
                                        : ReportTargetType.channel,
                                    targetId: conversation.id,
                                    conversationId: conversation.id,
                                    label: communityTitle(
                                      context,
                                      conversation,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            leading: const Icon(Icons.flag_outlined),
                            child: Text(l10n.communityReport),
                          ),
                          const SizedBox(height: 10),
                          shadcn.Button(
                            style: const shadcn.ButtonStyle.outline()
                                .withForegroundColor(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                            onPressed: _mutating
                                ? null
                                : conversation.isOwner
                                ? _delete
                                : _leave,
                            leading: Icon(
                              conversation.isOwner
                                  ? Icons.delete_outline_rounded
                                  : Icons.logout_rounded,
                            ),
                            child: Text(
                              conversation.isOwner
                                  ? l10n.communityDelete
                                  : l10n.communityLeave,
                            ),
                          ),
                        ],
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

  Widget _buildMissingContent() {
    if (_loading) {
      return const Center(child: shadcn.CircularProgressIndicator());
    }
    return CommunityStateMessage(
      icon: Icons.cloud_off_rounded,
      title: context.l10n.communityLoadOneError,
      body: communityErrorText(context, _error),
      actionLabel: context.l10n.tryAgain,
      onAction: _load,
    );
  }

  Widget _primaryAction(CommunityConversation conversation) {
    final l10n = context.l10n;
    if (!conversation.isMember) {
      final accountRole = ref.watch(authControllerProvider).state.account?.role;
      final canJoin =
          conversation.type == CommunityType.channel ||
          accountRole == UserRole.student;
      return shadcn.PrimaryButton(
        onPressed: canJoin && !_mutating ? _join : null,
        leading: const Icon(Icons.login_rounded),
        child: Text(
          canJoin ? l10n.communityJoinAction : l10n.communityCannotJoin,
        ),
      );
    }
    final open = widget.onOpenConversation;
    if (open == null) {
      return shadcn.SecondaryButton(
        onPressed: null,
        leading: const Icon(Icons.forum_outlined),
        child: Text(l10n.communityChatUnavailable),
      );
    }
    return shadcn.PrimaryButton(
      onPressed: () => open(conversation.id),
      leading: const Icon(Icons.forum_rounded),
      child: Text(l10n.communityOpenChat),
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
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return ref
        .watch(sharedMediaSummaryProvider(conversationId))
        .when(
          loading: () => const SizedBox.shrink(),
          error: (_, _) => shadcn.Card(
            padding: const EdgeInsets.all(4),
            child: AppActionRow(
              leading: Icon(Icons.refresh, color: muted),
              title: Text(l10n.sharedMediaLoadError),
              subtitle: Text(l10n.retry),
              onPressed: () =>
                  ref.invalidate(sharedMediaSummaryProvider(conversationId)),
            ),
          ),
          data: (data) {
            final kinds = data.available;
            if (kinds.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.sharedMedia,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 8),
                shadcn.Card(
                  padding: const EdgeInsets.all(4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final kind in kinds)
                        AppActionRow(
                          leading: Icon(kind.icon, size: 22, color: muted),
                          title: Text(
                            kind.countLabel(l10n, data.countOf(kind)),
                          ),
                          trailing: const Icon(Icons.navigate_next_rounded),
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
                ),
              ],
            );
          },
        );
  }
}

class _CommunityHeader extends StatelessWidget {
  const _CommunityHeader({required this.conversation});

  final CommunityConversation conversation;

  @override
  Widget build(BuildContext context) {
    final description = communityDescription(context, conversation);
    return Column(
      children: [
        CommunityAvatar(conversation: conversation, radius: 42),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                communityTitle(context, conversation),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            if (conversation.isProfessorChannel) ...[
              const SizedBox(width: 6),
              const Icon(Icons.verified_rounded, size: 22),
            ],
          ],
        ),
        if (conversation.handle != null) ...[
          const SizedBox(height: 4),
          Text(
            '@${conversation.handle}',
            textDirection: TextDirection.ltr,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.primary),
          ),
        ],
        if (description != null && description.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            description,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            shadcn.SecondaryBadge(
              leading: Icon(
                conversation.type == CommunityType.group
                    ? Icons.groups_rounded
                    : Icons.campaign_rounded,
                size: 18,
              ),
              child: Text(
                conversation.type == CommunityType.group
                    ? context.l10n.group
                    : context.l10n.channel,
              ),
            ),
            if (conversation.isProfessorChannel)
              shadcn.OutlineBadge(
                leading: const Icon(Icons.school_rounded, size: 18),
                child: Text(context.l10n.professor),
              ),
          ],
        ),
      ],
    );
  }
}
