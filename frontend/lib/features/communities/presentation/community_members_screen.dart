import 'package:university_messenger/core/widgets/list_skeleton.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_dialog.dart';
import 'package:university_messenger/core/widgets/app_form_fields.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_menu_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/features/communities/presentation/community_widgets.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

class CommunityMembersScreen extends ConsumerStatefulWidget {
  const CommunityMembersScreen({
    required this.conversation,
    this.promptToAdd = false,
    super.key,
  });

  final CommunityConversation conversation;

  /// Opens the add-member dialog as soon as the list has loaded.
  final bool promptToAdd;

  @override
  ConsumerState<CommunityMembersScreen> createState() =>
      _CommunityMembersScreenState();
}

enum _MemberAction { promote, demote, ban, remove }

class _CommunityMembersScreenState
    extends ConsumerState<CommunityMembersScreen> {
  List<CommunityMember>? _members;
  Object? _error;
  var _loading = true;
  final Set<String> _mutating = {};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    if (widget.promptToAdd && widget.conversation.canManage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_addMember());
      });
    }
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

  List<_MemberAction> _actionsFor(CommunityMember member) {
    final accountId = ref.read(authControllerProvider).state.account?.id;
    final actorRole = widget.conversation.myRole;
    if (!widget.conversation.canManage ||
        member.user.id == accountId ||
        member.role == CommunityMemberRole.owner ||
        (actorRole != CommunityMemberRole.owner &&
            member.role == CommunityMemberRole.admin)) {
      return const [];
    }
    return [
      if (actorRole == CommunityMemberRole.owner &&
          member.role != CommunityMemberRole.admin)
        _MemberAction.promote,
      if (member.role == CommunityMemberRole.admin) _MemberAction.demote,
      _MemberAction.ban,
      _MemberAction.remove,
    ];
  }

  Future<void> _perform(CommunityMember member, _MemberAction action) async {
    if (action == _MemberAction.ban || action == _MemberAction.remove) {
      final l10n = context.l10n;
      final banning = action == _MemberAction.ban;
      final name = member.user.displayName;
      final confirmed = await confirmCommunityAction(
        context,
        title: banning
            ? l10n.communityBanMemberTitle(name)
            : l10n.communityRemoveMemberTitle(name),
        body: banning
            ? l10n.communityBanMemberBody
            : l10n.communityRemoveMemberBody,
        confirmLabel: banning ? l10n.ban : l10n.remove,
        destructive: true,
      );
      if (!confirmed || !mounted) return;
    }
    setState(() => _mutating.add(member.user.id));
    try {
      final api = ref.read(communityApiProvider);
      if (action == _MemberAction.remove) {
        await api.removeMember(
          conversationId: widget.conversation.id,
          memberId: member.user.id,
        );
      } else {
        final role = switch (action) {
          _MemberAction.promote => CommunityMemberRole.admin,
          _MemberAction.demote =>
            widget.conversation.type == CommunityType.channel
                ? CommunityMemberRole.subscriber
                : CommunityMemberRole.member,
          _MemberAction.ban => CommunityMemberRole.banned,
          _MemberAction.remove => throw StateError('Handled above'),
        };
        await api.updateMember(
          conversationId: widget.conversation.id,
          memberId: member.user.id,
          role: role,
        );
      }
      await ref.read(chatRepositoryProvider).refreshConversations();
      if (!mounted) return;
      final l10n = context.l10n;
      showCommunityMessage(context, switch (action) {
        _MemberAction.promote => l10n.communityMemberPromoted,
        _MemberAction.demote => l10n.communityMemberDemoted,
        _MemberAction.ban => l10n.communityMemberBanned,
        _MemberAction.remove => l10n.communityMemberRemoved,
      });
      await _load();
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
    } finally {
      if (mounted) setState(() => _mutating.remove(member.user.id));
    }
  }

  Future<void> _addMember() async {
    var username = '';
    final handle = await showDialog<String>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(context.l10n.communityAddMember),
        content: AppTextFormField(
          label: context.l10n.username,
          autofocus: true,
          autocorrect: false,
          textDirection: TextDirection.ltr,
          leading: const Text('@'),
          onChanged: (value) => username = value.trim(),
        ),
        actions: [
          shadcn.GhostButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          shadcn.PrimaryButton(
            onPressed: () => Navigator.pop(context, username),
            child: Text(context.l10n.add),
          ),
        ],
      ),
    );
    if (!mounted || handle == null || handle.isEmpty) return;
    setState(() => _loading = true);
    try {
      final api = ref.read(communityApiProvider);
      final user = await api.resolveUser(handle);
      await api.addMember(
        conversationId: widget.conversation.id,
        userId: user.id,
        role: CommunityMemberRole.member,
      );
      await _load();
      if (mounted) {
        showCommunityMessage(
          context,
          context.l10n.communityMemberAdded(user.displayName),
        );
      }
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: IslandAppBar(
      title: Text(context.l10n.members),
      actions: [
        if (widget.conversation.canManage)
          AppIconButton(
            tooltip: context.l10n.communityAddMember,
            onPressed: _loading ? null : _addMember,
            icon: const AppIcon(Icons.person_add_alt_1_rounded),
          ),
        AppIconButton(
          tooltip: context.l10n.refresh,
          onPressed: _loading ? null : _load,
          icon: const AppIcon(Icons.refresh_rounded),
        ),
      ],
    ),
    body: CommunityContent(child: _buildBody()),
  );

  Widget _buildBody() {
    final l10n = context.l10n;
    if (_loading && _members == null) {
      return const ListSkeleton();
    }
    if (_error != null && _members == null) {
      return CommunityStateMessage(
        icon: Icons.cloud_off_rounded,
        title: l10n.communityLoadMembersError,
        body: communityErrorText(context, _error),
        actionLabel: l10n.tryAgain,
        onAction: _load,
      );
    }
    final members = _members ?? const <CommunityMember>[];
    if (members.isEmpty) {
      return CommunityStateMessage(
        icon: Icons.group_off_outlined,
        title: l10n.communityNoMembers,
        body: l10n.communityNoMembersBody,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 24),
        itemCount: members.length,
        separatorBuilder: (context, _) => Padding(
          padding: const EdgeInsetsDirectional.only(start: 72),
          child: shadcn.Divider(),
        ),
        itemBuilder: (context, index) {
          final member = members[index];
          final actions = _actionsFor(member);
          final mutating = _mutating.contains(member.user.id);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: AppItemRow(
              leading: PresenceAvatar(
                userId: member.user.id,
                id: member.user.avatarId,
                isOnline: member.user.isOnline,
                fallback: CircleAvatar(
                  child: Text(
                    member.user.displayName.characters.first.toUpperCase(),
                  ),
                ),
              ),
              title: Text(
                member.user.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(_roleLabel(l10n, member.role)),
              trailing: mutating
                  ? const SizedBox.square(
                      dimension: 22,
                      child: shadcn.CircularProgressIndicator(strokeWidth: 2),
                    )
                  : actions.isEmpty
                  ? null
                  : AppMenuButton<_MemberAction>(
                      tooltip: l10n.communityManageMember,
                      icon: const AppIcon(Icons.more_vert_rounded),
                      onSelected: (action) => _perform(member, action),
                      items: [
                        for (final action in actions)
                          (
                            value: action,
                            icon: _actionIcon(action),
                            label: _actionLabel(l10n, action),
                          ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

String _roleLabel(AppLocalizations l10n, CommunityMemberRole role) =>
    switch (role) {
      CommunityMemberRole.owner => l10n.communityOwnerRole,
      CommunityMemberRole.admin => l10n.communityAdminRole,
      CommunityMemberRole.member => l10n.communityMemberRole,
      CommunityMemberRole.subscriber => l10n.communitySubscriberRole,
      CommunityMemberRole.banned => l10n.communityBannedRole,
    };

String _actionLabel(AppLocalizations l10n, _MemberAction action) =>
    switch (action) {
      _MemberAction.promote => l10n.communityPromoteMember,
      _MemberAction.demote => l10n.communityDemoteMember,
      _MemberAction.ban => l10n.communityBanMember,
      _MemberAction.remove => l10n.communityRemoveMember,
    };

IconData _actionIcon(_MemberAction action) => switch (action) {
  _MemberAction.promote => Icons.admin_panel_settings_outlined,
  _MemberAction.demote => Icons.person_outline_rounded,
  _MemberAction.ban => Icons.block_rounded,
  _MemberAction.remove => Icons.person_remove_outlined,
};
