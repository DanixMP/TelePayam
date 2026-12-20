import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/app_form_fields.dart';
import 'package:university_messenger/core/widgets/app_tabs.dart';
import 'package:university_messenger/core/widgets/async_primary_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/features/communities/presentation/community_widgets.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

enum CommunityCreationKind { group, channel }

class CommunityCreateScreen extends ConsumerStatefulWidget {
  const CommunityCreateScreen({
    this.initialKind = CommunityCreationKind.channel,
    this.onCreated,
    super.key,
  });

  final CommunityCreationKind initialKind;
  final ValueChanged<CommunityConversation>? onCreated;

  @override
  ConsumerState<CommunityCreateScreen> createState() =>
      _CommunityCreateScreenState();
}

class _CommunityCreateScreenState extends ConsumerState<CommunityCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _handleController = TextEditingController();
  late CommunityCreationKind _kind = widget.initialKind;
  var _visibility = CommunityVisibility.public;
  var _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _handleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final api = ref.read(communityApiProvider);
      final conversation = _kind == CommunityCreationKind.group
          ? await api.createGroup(
              title: _titleController.text,
              description: _descriptionController.text,
              visibility: _visibility,
              handle: _handleController.text,
            )
          : await api.createChannel(
              title: _titleController.text,
              description: _descriptionController.text,
              visibility: _visibility,
              handle: _handleController.text,
            );
      await ref.read(chatRepositoryProvider).refreshConversations();
      if (!mounted) return;
      widget.onCreated?.call(conversation);
      Navigator.pop(context, conversation);
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final role = ref.watch(authControllerProvider).state.account?.role;
    final canCreateChannel =
        role == UserRole.student || role == UserRole.professor;
    final canCreateGroup = role == UserRole.student;
    if (_kind == CommunityCreationKind.group && !canCreateGroup) {
      return Scaffold(
        body: SafeArea(
          child: CommunityStateMessage(
            icon: Icons.lock_outline_rounded,
            title: l10n.communityGroupsUnavailable,
            body: l10n.communityGroupsUnavailableBody,
          ),
        ),
      );
    }
    if (!canCreateChannel) {
      return Scaffold(
        body: SafeArea(
          child: CommunityStateMessage(
            icon: Icons.lock_outline_rounded,
            title: l10n.communityChannelsUnavailable,
            body: l10n.communityChannelsUnavailableBody,
          ),
        ),
      );
    }
    return Scaffold(
      appBar: IslandAppBar(
        title: Text(
          _kind == CommunityCreationKind.group
              ? l10n.communityCreateStudentGroup
              : l10n.createChannel,
        ),
      ),
      body: CommunityContent(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 32),
            children: [
              if (canCreateGroup)
                AppTabs(
                  tabs: [Text(l10n.communityStudentGroup), Text(l10n.channel)],
                  index: _kind.index,
                  onChanged: (index) => setState(
                    () => _kind = CommunityCreationKind.values[index],
                  ),
                ),
              if (canCreateGroup) const SizedBox(height: 24),
              AppTextFormField(
                controller: _titleController,
                autofocus: true,
                maxLength: 180,
                textCapitalization: TextCapitalization.sentences,
                label: l10n.name,
                validator: (value) => value == null || value.trim().isEmpty
                    ? l10n.enterName
                    : null,
              ),
              const SizedBox(height: 12),
              AppTextFormField(
                controller: _descriptionController,
                maxLength: 1000,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                label: l10n.descriptionOptional,
              ),
              const SizedBox(height: 4),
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
              const SizedBox(height: 20),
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
                description: _visibility == CommunityVisibility.public
                    ? l10n.communityHandleRequired
                    : null,
                validator: (value) {
                  final handle = value?.trim() ?? '';
                  if (_visibility == CommunityVisibility.public &&
                      handle.isEmpty) {
                    return l10n.communityHandleRequired;
                  }
                  return null;
                },
              ),
              if (_kind == CommunityCreationKind.channel &&
                  role == UserRole.professor) ...[
                const SizedBox(height: 4),
                shadcn.Alert(
                  leading: const AppIcon(
                    Icons.verified_rounded,
                    size: AppIconSize.md,
                  ),
                  title: Text(l10n.communityProfessorChannel),
                  content: Text(l10n.communityProfessorChannelHelp),
                ),
              ],
              const SizedBox(height: 28),
              AsyncPrimaryButton(
                onPressed: _submit,
                isLoading: _submitting,
                icon: Icons.add_rounded,
                label: _kind == CommunityCreationKind.group
                    ? l10n.createGroup
                    : l10n.createChannel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
