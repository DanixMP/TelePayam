import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_dialog.dart';
import 'package:university_messenger/core/widgets/app_form_fields.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_menu_button.dart';
import 'package:university_messenger/core/widgets/app_tabs.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/features/communities/presentation/community_create_screen.dart';
import 'package:university_messenger/features/communities/presentation/community_info_screen.dart';
import 'package:university_messenger/features/communities/presentation/community_widgets.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

class CommunityDiscoverScreen extends ConsumerStatefulWidget {
  const CommunityDiscoverScreen({this.onOpenConversation, super.key});

  final ValueChanged<String>? onOpenConversation;

  @override
  ConsumerState<CommunityDiscoverScreen> createState() =>
      _CommunityDiscoverScreenState();
}

class _CommunityDiscoverScreenState
    extends ConsumerState<CommunityDiscoverScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<CommunityConversation>? _items;
  Object? _error;
  var _loading = true;
  var _professorChannelsOnly = false;
  var _joiningInvite = false;
  final Set<String> _joining = {};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _debounce?.cancel();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await ref
          .read(communityApiProvider)
          .discover(
            professorChannels: _professorChannelsOnly,
            query: _searchController.text,
          );
      if (mounted) setState(() => _items = items);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _searchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _load);
  }

  Future<void> _join(CommunityConversation conversation) async {
    setState(() => _joining.add(conversation.id));
    try {
      final joined = await ref.read(communityApiProvider).join(conversation.id);
      await ref.read(chatRepositoryProvider).refreshConversations();
      if (!mounted) return;
      setState(() {
        _items = _items
            ?.map((item) => item.id == joined.id ? joined : item)
            .toList();
      });
      showCommunityMessage(
        context,
        context.l10n.communityJoined(communityTitle(context, joined)),
      );
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
    } finally {
      if (mounted) setState(() => _joining.remove(conversation.id));
    }
  }

  Future<void> _joinWithInvite() async {
    var invite = '';
    final token = await showDialog<String>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(context.l10n.communityJoinWithInvite),
        content: AppTextFormField(
          label: context.l10n.communityInviteToken,
          placeholder: context.l10n.communityPasteInvite,
          autofocus: true,
          autocorrect: false,
          textDirection: TextDirection.ltr,
          onChanged: (value) => invite = value.trim(),
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) Navigator.pop(context, value.trim());
          },
        ),
        actions: [
          shadcn.GhostButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          shadcn.PrimaryButton(
            onPressed: () {
              if (invite.isNotEmpty) Navigator.pop(context, invite);
            },
            child: Text(context.l10n.communityJoin),
          ),
        ],
      ),
    );
    if (token == null || !mounted) return;
    setState(() => _joiningInvite = true);
    try {
      final conversation = await ref
          .read(communityApiProvider)
          .joinInvite(token);
      await ref.read(chatRepositoryProvider).refreshConversations();
      if (!mounted) return;
      showCommunityMessage(
        context,
        context.l10n.communityJoined(communityTitle(context, conversation)),
      );
      _openInfo(conversation);
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
    } finally {
      if (mounted) setState(() => _joiningInvite = false);
    }
  }

  void _openInfo(CommunityConversation conversation) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CommunityInfoScreen(
          conversationId: conversation.id,
          initialConversation: conversation,
          onOpenConversation: widget.onOpenConversation,
        ),
      ),
    );
  }

  Future<void> _openCreate(CommunityCreationKind kind) async {
    final created = await Navigator.of(context).push<CommunityConversation>(
      MaterialPageRoute<CommunityConversation>(
        builder: (_) => CommunityCreateScreen(initialKind: kind),
      ),
    );
    if (created != null) {
      await _load();
      if (mounted) _openInfo(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final account = ref.watch(authControllerProvider).state.account;
    final role = account?.role;
    final roleAllowed = role == UserRole.student || role == UserRole.professor;
    return Scaffold(
      appBar: IslandAppBar(
        title: Text(l10n.discoverCommunities),
        actions: [
          if (roleAllowed)
            AppIconButton(
              tooltip: l10n.communityJoinWithInvite,
              onPressed: _joiningInvite ? null : _joinWithInvite,
              icon: _joiningInvite
                  ? const SizedBox.square(
                      dimension: 20,
                      child: shadcn.CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const AppIcon(Icons.add_link_rounded),
            ),
          if (roleAllowed)
            AppMenuButton<CommunityCreationKind>(
              tooltip: l10n.communityCreate,
              icon: const AppIcon(Icons.add_rounded),
              onSelected: _openCreate,
              items: [
                if (role == UserRole.student)
                  (
                    value: CommunityCreationKind.group,
                    icon: Icons.groups_rounded,
                    label: l10n.communityStudentGroup,
                  ),
                (
                  value: CommunityCreationKind.channel,
                  icon: Icons.campaign_rounded,
                  label: l10n.channel,
                ),
              ],
            ),
        ],
      ),
      body: !roleAllowed
          ? CommunityStateMessage(
              icon: Icons.lock_outline_rounded,
              title: l10n.communityUnavailable,
              body: l10n.communityUnavailableBody,
            )
          : CommunityContent(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      12,
                      16,
                      8,
                    ),
                    child: Semantics(
                      label: l10n.communitySearch,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: shadcn.TextField(
                          controller: _searchController,
                          placeholder: ExcludeSemantics(
                            child: Text(l10n.communitySearch),
                          ),
                          textInputAction: TextInputAction.search,
                          padding: const EdgeInsetsDirectional.only(
                            start: 14,
                            end: 4,
                          ),
                          features: [
                            const shadcn.InputLeadingFeature(
                              AppIcon(
                                Icons.search_rounded,
                                size: AppIconSize.md,
                              ),
                            ),
                            if (_searchController.text.isNotEmpty)
                              shadcn.InputTrailingFeature(
                                AppIconButton(
                                  tooltip: l10n.clearSearch,
                                  onPressed: () {
                                    _searchController.clear();
                                    _load();
                                  },
                                  icon: const AppIcon(
                                    Icons.close_rounded,
                                    size: AppIconSize.md,
                                  ),
                                ),
                              ),
                          ],
                          onChanged: (value) {
                            setState(() {});
                            _searchChanged(value);
                          },
                          onSubmitted: (_) => _load(),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 8),
                    child: AppTabs(
                      tabs: [
                        Text(l10n.communityAllPublic),
                        Text(l10n.communityProfessorChannels),
                      ],
                      index: _professorChannelsOnly ? 1 : 0,
                      onChanged: (index) {
                        setState(() => _professorChannelsOnly = index == 1);
                        _load();
                      },
                    ),
                  ),
                  if (_loading)
                    const shadcn.LinearProgressIndicator(minHeight: 2),
                  Expanded(child: _buildResults()),
                ],
              ),
            ),
    );
  }

  Widget _buildResults() {
    final l10n = context.l10n;
    if (_error != null && _items == null) {
      return CommunityStateMessage(
        icon: Icons.cloud_off_rounded,
        title: l10n.communityLoadError,
        body: communityErrorText(context, _error),
        actionLabel: l10n.tryAgain,
        onAction: _load,
      );
    }
    final items = _items ?? const <CommunityConversation>[];
    if (!_loading && items.isEmpty) {
      return CommunityStateMessage(
        icon: Icons.travel_explore_rounded,
        title: l10n.communityNotFoundList,
        body: _searchController.text.trim().isEmpty
            ? l10n.communityNoPublic
            : l10n.communityNoMatches,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 24),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 2),
        itemBuilder: (context, index) {
          final conversation = items[index];
          final joining = _joining.contains(conversation.id);
          return shadcn.Card(
            padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 12, 4),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: AppActionRow(
                    onPressed: () => _openInfo(conversation),
                    leading: CommunityAvatar(conversation: conversation),
                    title: Row(
                      spacing: 6,
                      children: [
                        Flexible(
                          child: Text(
                            communityTitle(context, conversation),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (conversation.isProfessorChannel)
                          const AppIcon(
                            Icons.verified_rounded,
                            size: AppIconSize.sm,
                          ),
                      ],
                    ),
                    subtitle: Text(
                      [
                        if (conversation.handle != null)
                          '\u2066@${conversation.handle}\u2069',
                        l10n.membersCount(conversation.memberCount),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: conversation.isMember
                        ? const AppIcon(Icons.navigate_next_rounded)
                        : null,
                  ),
                ),
                if (!conversation.isMember)
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: shadcn.SecondaryButton(
                      onPressed: joining ? null : () => _join(conversation),
                      child: joining
                          ? const SizedBox.square(
                              dimension: 18,
                              child: shadcn.CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : Text(l10n.communityJoin),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
