import 'package:university_messenger/core/widgets/list_skeleton.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_menu_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/features/communities/presentation/community_strings.dart';
import 'package:university_messenger/features/communities/presentation/community_widgets.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

/// Lists the owner and administrators. Only the owner can add or remove them.
class CommunityAdminsScreen extends ConsumerStatefulWidget {
  const CommunityAdminsScreen({required this.conversation, super.key});

  final CommunityConversation conversation;

  @override
  ConsumerState<CommunityAdminsScreen> createState() =>
      _CommunityAdminsScreenState();
}

class _CommunityAdminsScreenState extends ConsumerState<CommunityAdminsScreen> {
  List<CommunityMember>? _members;
  Object? _error;
  var _loading = true;
  final Set<String> _mutating = {};

  bool get _isOwner => widget.conversation.isOwner;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final members = await ref
          .read(communityApiProvider)
          .listMembers(widget.conversation.id);
      if (mounted) setState(() => _members = members);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setRole(CommunityMember member, bool admin) async {
    setState(() => _mutating.add(member.user.id));
    try {
      await ref
          .read(communityApiProvider)
          .updateMember(
            conversationId: widget.conversation.id,
            memberId: member.user.id,
            role: admin
                ? CommunityMemberRole.admin
                : widget.conversation.type == CommunityType.channel
                ? CommunityMemberRole.subscriber
                : CommunityMemberRole.member,
          );
      await ref.read(chatRepositoryProvider).refreshConversations();
      if (!mounted) return;
      final l10n = context.l10n;
      showCommunityMessage(
        context,
        admin ? l10n.communityMemberPromoted : l10n.communityMemberDemoted,
      );
      await _load();
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
    } finally {
      if (mounted) setState(() => _mutating.remove(member.user.id));
    }
  }

  Future<void> _addAdministrator() async {
    final accountId = ref.read(authControllerProvider).state.account?.id;
    final candidates = (_members ?? const <CommunityMember>[])
        .where(
          (member) =>
              member.user.id != accountId &&
              (member.role == CommunityMemberRole.member ||
                  member.role == CommunityMemberRole.subscriber),
        )
        .toList();
    final l10n = context.l10n;
    final chosen = await showModalBottomSheet<CommunityMember>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 8),
                child: Text(
                  l10n.communityChooseAdministrator,
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
              ),
              if (candidates.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.communityNoAdminCandidates,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                    itemCount: candidates.length,
                    itemBuilder: (context, index) {
                      final member = candidates[index];
                      return AppActionRow(
                        leading: _MemberAvatar(member: member),
                        title: Text(
                          member.user.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () => Navigator.pop(sheetContext, member),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) await _setRole(chosen, true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: IslandAppBar(
        title: Text(l10n.communityAdministrators),
        actions: [
          if (_isOwner)
            AppIconButton(
              tooltip: l10n.communityAddAdministrator,
              onPressed: _loading || _members == null
                  ? null
                  : _addAdministrator,
              icon: const AppIcon(Icons.person_add_alt_1_rounded),
            ),
        ],
      ),
      body: CommunityContent(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    final l10n = context.l10n;
    if (_loading && _members == null) {
      return const ListSkeleton();
    }
    if (_error != null && _members == null) {
      return CommunityStateMessage(
        icon: Icons.cloud_off_rounded,
        title: l10n.communityAdminsLoadError,
        body: communityErrorText(context, _error),
        actionLabel: l10n.tryAgain,
        onAction: _load,
      );
    }
    final admins =
        (_members ?? const <CommunityMember>[])
            .where(
              (member) =>
                  member.role == CommunityMemberRole.owner ||
                  member.role == CommunityMemberRole.admin,
            )
            .toList()
          ..sort(
            (a, b) => (a.role == CommunityMemberRole.owner ? 0 : 1).compareTo(
              b.role == CommunityMemberRole.owner ? 0 : 1,
            ),
          );
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 24),
        itemCount: admins.length,
        separatorBuilder: (context, _) => Padding(
          padding: const EdgeInsetsDirectional.only(start: 72),
          child: shadcn.Divider(),
        ),
        itemBuilder: (context, index) {
          final member = admins[index];
          final mutating = _mutating.contains(member.user.id);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: AppItemRow(
              leading: _MemberAvatar(member: member),
              title: Text(
                member.user.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Align(
                alignment: AlignmentDirectional.centerStart,
                child: CommunityRoleBadge(role: member.role),
              ),
              trailing: mutating
                  ? const SizedBox.square(
                      dimension: 22,
                      child: shadcn.CircularProgressIndicator(strokeWidth: 2),
                    )
                  : _isOwner && member.role == CommunityMemberRole.admin
                  ? AppMenuButton<bool>(
                      tooltip: l10n.communityManageMember,
                      icon: const AppIcon(Icons.more_vert_rounded),
                      onSelected: (_) => _setRole(member, false),
                      items: [
                        (
                          value: false,
                          icon: Icons.person_outline_rounded,
                          label: l10n.communityDemoteMember,
                        ),
                      ],
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}

class _MemberAvatar extends StatelessWidget {
  const _MemberAvatar({required this.member});

  final CommunityMember member;

  @override
  Widget build(BuildContext context) => PresenceAvatar(
    userId: member.user.id,
    id: member.user.avatarId,
    isOnline: member.user.isOnline,
    fallback: CircleAvatar(
      child: Text(member.user.displayName.characters.first.toUpperCase()),
    ),
  );
}
