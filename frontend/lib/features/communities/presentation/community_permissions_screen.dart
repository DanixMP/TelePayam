import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/core/utils/validators.dart';
import 'package:university_messenger/core/widgets/app_form_fields.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_switch_row.dart';
import 'package:university_messenger/core/widgets/async_primary_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/features/communities/presentation/community_strings.dart';
import 'package:university_messenger/features/communities/presentation/community_widgets.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

bool communitySettingBool(
  CommunityConversation conversation,
  String key,
  bool fallback,
) {
  final value = conversation.settings[key];
  return value is bool ? value : fallback;
}

int communitySettingInt(
  CommunityConversation conversation,
  String key,
  int fallback,
) {
  final value = conversation.settings[key];
  return value is num ? value.toInt() : fallback;
}

/// How many of the permission switches this kind of conversation exposes are
/// currently on, for the "2/2" hint on the management list.
({int enabled, int total}) communityPermissionCount(
  CommunityConversation conversation,
) {
  final values = [
    if (conversation.type == CommunityType.group)
      communitySettingBool(conversation, 'members_can_post', true),
    if (conversation.type == CommunityType.channel)
      communitySettingBool(conversation, 'comments_enabled', true),
    communitySettingBool(conversation, 'members_can_invite', true),
  ];
  return (enabled: values.where((value) => value).length, total: values.length);
}

class CommunityPermissionsScreen extends ConsumerStatefulWidget {
  const CommunityPermissionsScreen({required this.conversation, super.key});

  final CommunityConversation conversation;

  @override
  ConsumerState<CommunityPermissionsScreen> createState() =>
      _CommunityPermissionsScreenState();
}

class _CommunityPermissionsScreenState
    extends ConsumerState<CommunityPermissionsScreen> {
  late CommunityConversation _conversation = widget.conversation;
  late final _slowModeController = TextEditingController(
    text: communitySettingInt(
      widget.conversation,
      'slow_mode_seconds',
      0,
    ).toString(),
  );
  late var _membersCanPost = communitySettingBool(
    widget.conversation,
    'members_can_post',
    widget.conversation.type == CommunityType.group,
  );
  late var _membersCanInvite = communitySettingBool(
    widget.conversation,
    'members_can_invite',
    true,
  );
  late var _commentsEnabled = communitySettingBool(
    widget.conversation,
    'comments_enabled',
    true,
  );
  var _saving = false;

  bool get _isGroup => _conversation.type == CommunityType.group;

  @override
  void dispose() {
    _slowModeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final slowMode = int.tryParse(asciiDigits(_slowModeController.text.trim()));
    if (slowMode == null || slowMode < 0 || slowMode > 86400) {
      showCommunityMessage(context, context.l10n.communitySlowModeInvalid);
      return;
    }
    setState(() => _saving = true);
    try {
      final updated = await ref
          .read(communityApiProvider)
          .updateSettings(
            conversationId: _conversation.id,
            slowModeSeconds: slowMode,
            membersCanPost: _membersCanPost,
            membersCanInvite: _membersCanInvite,
            commentsEnabled: _commentsEnabled,
          );
      if (!mounted) return;
      setState(() => _conversation = updated);
      showCommunityMessage(context, context.l10n.communitySettingsSaved);
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _close() => Navigator.pop(context, _conversation);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: IslandAppBar(
          leading: AppBackButton(onPressed: _close),
          title: Text(l10n.communityPermissions),
        ),
        body: CommunityContent(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 36),
            children: [
              shadcn.Card(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    if (_isGroup)
                      AppSwitchRow(
                        value: _membersCanPost,
                        onChanged: (value) =>
                            setState(() => _membersCanPost = value),
                        title: Text(l10n.communityMembersCanPost),
                        subtitle: Text(l10n.communityMembersCanPostHelp),
                      )
                    else
                      AppSwitchRow(
                        value: _commentsEnabled,
                        onChanged: (value) =>
                            setState(() => _commentsEnabled = value),
                        title: Text(l10n.communityCommentsEnabled),
                        subtitle: Text(l10n.communityCommentsEnabledHelp),
                      ),
                    const shadcn.Divider(),
                    AppSwitchRow(
                      value: _membersCanInvite,
                      onChanged: (value) =>
                          setState(() => _membersCanInvite = value),
                      title: Text(l10n.communityMembersCanInvite),
                      subtitle: Text(l10n.communityMembersCanInviteHelp),
                    ),
                  ],
                ),
              ),
              if (_isGroup) ...[
                const SizedBox(height: 20),
                AppTextFormField(
                  controller: _slowModeController,
                  keyboardType: TextInputType.number,
                  label: l10n.communitySlowMode,
                  description: l10n.communitySlowModeHelp,
                  textDirection: TextDirection.ltr,
                ),
              ],
              const SizedBox(height: 24),
              AsyncPrimaryButton(
                onPressed: _save,
                isLoading: _saving,
                icon: Icons.save_outlined,
                label: l10n.saveSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
