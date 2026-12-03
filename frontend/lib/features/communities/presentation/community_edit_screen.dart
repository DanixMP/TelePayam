import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/utils/validators.dart';
import 'package:university_messenger/core/widgets/app_form_fields.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_switch_row.dart';
import 'package:university_messenger/core/widgets/async_primary_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/features/communities/presentation/community_widgets.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class CommunityEditScreen extends ConsumerStatefulWidget {
  const CommunityEditScreen({required this.conversation, super.key});

  final CommunityConversation conversation;

  @override
  ConsumerState<CommunityEditScreen> createState() =>
      _CommunityEditScreenState();
}

class _CommunityEditScreenState extends ConsumerState<CommunityEditScreen> {
  final _metadataKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(
    text: widget.conversation.title,
  );
  final _descriptionController = TextEditingController();
  String? _shownDescription;
  late final _handleController = TextEditingController(
    text: widget.conversation.handle,
  );
  late final _slowModeController = TextEditingController(
    text: _settingInt('slow_mode_seconds', 0).toString(),
  );
  late var _visibility = widget.conversation.visibility;
  late var _membersCanPost = _settingBool(
    'members_can_post',
    widget.conversation.type == CommunityType.group,
  );
  late var _membersCanInvite = _settingBool('members_can_invite', true);
  late var _commentsEnabled = _settingBool('comments_enabled', true);
  late CommunityConversation _conversation = widget.conversation;
  var _savingMetadata = false;
  var _savingSettings = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final display = communityDescription(context, _conversation) ?? '';
    if (_shownDescription == null ||
        _descriptionController.text == _shownDescription) {
      _descriptionController.text = display;
    }
    _shownDescription = display;
  }

  bool _settingBool(String key, bool fallback) {
    final value = widget.conversation.settings[key];
    return value is bool ? value : fallback;
  }

  int _settingInt(String key, int fallback) {
    final value = widget.conversation.settings[key];
    return value is num ? value.toInt() : fallback;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _handleController.dispose();
    _slowModeController.dispose();
    super.dispose();
  }

  Future<void> _saveMetadata() async {
    if (!_metadataKey.currentState!.validate()) return;
    setState(() => _savingMetadata = true);
    try {
      final updated = await ref
          .read(communityApiProvider)
          .updateMetadata(
            conversationId: _conversation.id,
            title: _titleController.text,
            description: _descriptionController.text,
            updateDescription: _descriptionController.text != _shownDescription,
            visibility: _visibility,
            handle: _handleController.text,
          );
      await ref.read(chatRepositoryProvider).refreshConversations();
      if (!mounted) return;
      setState(() => _conversation = updated);
      _shownDescription = communityDescription(context, updated) ?? '';
      showCommunityMessage(context, context.l10n.communityDetailsSaved);
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
    } finally {
      if (mounted) setState(() => _savingMetadata = false);
    }
  }

  Future<void> _saveSettings() async {
    final slowMode = int.tryParse(asciiDigits(_slowModeController.text.trim()));
    if (slowMode == null || slowMode < 0 || slowMode > 86400) {
      showCommunityMessage(context, context.l10n.communitySlowModeInvalid);
      return;
    }
    setState(() => _savingSettings = true);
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
      if (mounted) setState(() => _savingSettings = false);
    }
  }

  void _close() => Navigator.pop(context, _conversation);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: IslandAppBar(
        leading: AppBackButton(onPressed: _close),
        title: Text(l10n.communityDetailsAndSettings),
      ),
      body: CommunityContent(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 36),
          children: [
            Form(
              key: _metadataKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.communityDetails,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  AppTextFormField(
                    controller: _titleController,
                    maxLength: 180,
                    textCapitalization: TextCapitalization.sentences,
                    label: l10n.name,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? l10n.enterName
                        : null,
                  ),
                  const SizedBox(height: 8),
                  AppTextFormField(
                    controller: _descriptionController,
                    maxLength: 1000,
                    minLines: 3,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    label: l10n.descriptionOptional,
                  ),
                  const SizedBox(height: 8),
                  AppSelect<CommunityVisibility>(
                    value: _visibility,
                    label: l10n.visibility,
                    options: CommunityVisibility.values,
                    optionLabel: (visibility) =>
                        visibility == CommunityVisibility.public
                        ? l10n.publicVisibility
                        : l10n.privateVisibility,
                    onChanged: (value) =>
                        setState(() => _visibility = value ?? _visibility),
                  ),
                  const SizedBox(height: 16),
                  AppTextFormField(
                    controller: _handleController,
                    maxLength: 32,
                    autocorrect: false,
                    textCapitalization: TextCapitalization.none,
                    textDirection: TextDirection.ltr,
                    leading: const Text('@'),
                    label: _visibility == CommunityVisibility.public
                        ? l10n.username
                        : l10n.handleOptional,
                    validator: (value) {
                      if (_visibility == CommunityVisibility.public &&
                          (value == null || value.trim().isEmpty)) {
                        return l10n.communityHandleRequired;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  AsyncPrimaryButton(
                    onPressed: _saveMetadata,
                    isLoading: _savingMetadata,
                    icon: Icons.save_outlined,
                    label: l10n.communitySaveDetails,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),
            Text(
              l10n.communityConversationSettings,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            AppTextFormField(
              controller: _slowModeController,
              keyboardType: TextInputType.number,
              label: l10n.communitySlowMode,
              description: l10n.communitySlowModeHelp,
              textDirection: TextDirection.ltr,
            ),
            const SizedBox(height: 12),
            shadcn.Card(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  AppSwitchRow(
                    value: _membersCanPost,
                    onChanged: (value) =>
                        setState(() => _membersCanPost = value),
                    title: Text(l10n.communityMembersCanPost),
                    subtitle: Text(l10n.communityMembersCanPostHelp),
                  ),
                  const shadcn.Divider(),
                  AppSwitchRow(
                    value: _membersCanInvite,
                    onChanged: (value) =>
                        setState(() => _membersCanInvite = value),
                    title: Text(l10n.communityMembersCanInvite),
                    subtitle: Text(l10n.communityMembersCanInviteHelp),
                  ),
                  const shadcn.Divider(),
                  AppSwitchRow(
                    value: _commentsEnabled,
                    onChanged: (value) =>
                        setState(() => _commentsEnabled = value),
                    title: Text(l10n.communityCommentsEnabled),
                    subtitle: Text(l10n.communityCommentsEnabledHelp),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            shadcn.SecondaryButton(
              onPressed: _savingSettings ? null : _saveSettings,
              leading: _savingSettings
                  ? const SizedBox.square(
                      dimension: 18,
                      child: shadcn.CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.tune_rounded),
              child: Text(l10n.saveSettings),
            ),
          ],
        ),
      ),
    );
  }
}
