import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_form_fields.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/features/communities/presentation/community_admins_screen.dart';
import 'package:university_messenger/features/communities/presentation/community_invites_screen.dart';
import 'package:university_messenger/features/communities/presentation/community_members_screen.dart';
import 'package:university_messenger/features/communities/presentation/community_permissions_screen.dart';
import 'package:university_messenger/features/communities/presentation/community_strings.dart';
import 'package:university_messenger/features/communities/presentation/community_type_screen.dart';
import 'package:university_messenger/features/communities/presentation/community_widgets.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

/// What the management screen hands back to the info screen.
class CommunityEditResult {
  const CommunityEditResult(this.conversation, {this.deleted = false});

  final CommunityConversation conversation;
  final bool deleted;
}

class CommunityEditScreen extends ConsumerStatefulWidget {
  const CommunityEditScreen({required this.conversation, super.key});

  final CommunityConversation conversation;

  @override
  ConsumerState<CommunityEditScreen> createState() =>
      _CommunityEditScreenState();
}

class _CommunityEditScreenState extends ConsumerState<CommunityEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(
    text: widget.conversation.title,
  );
  final _descriptionController = TextEditingController();
  String? _shownDescription;
  late CommunityConversation _conversation = widget.conversation;
  late String? _avatarId = widget.conversation.avatarId;
  var _avatarChanged = false;
  var _uploadingAvatar = false;
  var _saving = false;
  var _deleting = false;
  List<CommunityMember>? _members;
  List<CommunityInvite>? _invites;

  @override
  void initState() {
    super.initState();
    unawaited(_loadCounts());
  }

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

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadCounts() async {
    final api = ref.read(communityApiProvider);
    try {
      final members = await api.listMembers(_conversation.id);
      if (mounted) setState(() => _members = members);
    } catch (_) {
      // The counts are a convenience; the rows still open their screens.
    }
    try {
      final invites = await api.listInvites(_conversation.id);
      if (mounted) setState(() => _invites = invites);
    } catch (_) {
      // Same as above.
    }
  }

  Future<void> _pickAvatar() async {
    final l10n = context.l10n;
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: l10n.photo,
          extensions: const ['jpg', 'jpeg', 'png', 'webp'],
          mimeTypes: const ['image/jpeg', 'image/png', 'image/webp'],
          uniformTypeIdentifiers: const [
            'public.jpeg',
            'public.png',
            'org.webmproject.webp',
          ],
        ),
      ],
    );
    if (!mounted || file == null) return;
    setState(() => _uploadingAvatar = true);
    try {
      final media = await ref.read(mediaClientProvider).upload(file);
      if (!mounted) return;
      setState(() {
        _avatarId = media.id;
        _avatarChanged = true;
      });
    } catch (_) {
      if (mounted) showCommunityMessage(context, l10n.communityPhotoError);
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _avatarOptions() async {
    if (_avatarId == null) return _pickAvatar();
    final l10n = context.l10n;
    final remove = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppActionRow(
              leading: const AppIcon(Icons.photo_camera_outlined),
              title: Text(l10n.communityChangePhoto),
              onPressed: () => Navigator.pop(sheetContext, false),
            ),
            AppActionRow(
              leading: AppIcon(
                Icons.delete_outline_rounded,
                color: Theme.of(sheetContext).colorScheme.error,
              ),
              title: Text(l10n.communityRemovePhoto),
              onPressed: () => Navigator.pop(sheetContext, true),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || remove == null) return;
    if (remove) {
      setState(() {
        _avatarId = null;
        _avatarChanged = true;
      });
    } else {
      await _pickAvatar();
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final updated = await ref
          .read(communityApiProvider)
          .updateMetadata(
            conversationId: _conversation.id,
            title: _titleController.text,
            description: _descriptionController.text,
            updateDescription: _descriptionController.text != _shownDescription,
            visibility: _conversation.visibility,
            handle: _conversation.handle,
            updateAvatar: _avatarChanged,
            avatarId: _avatarId,
          );
      await ref.read(chatRepositoryProvider).refreshConversations();
      if (!mounted) return;
      setState(() {
        _conversation = updated;
        _avatarId = updated.avatarId;
        _avatarChanged = false;
      });
      _shownDescription = communityDescription(context, updated) ?? '';
      showCommunityMessage(context, context.l10n.communityDetailsSaved);
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final confirmed = await confirmCommunityAction(
      context,
      title: l10n.communityDeleteTitle(communityTitle(context, _conversation)),
      body: l10n.communityDeleteBody,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(communityApiProvider).delete(_conversation.id);
      await ref.read(chatRepositoryProvider).refreshConversations();
      if (mounted) {
        Navigator.pop(
          context,
          CommunityEditResult(_conversation, deleted: true),
        );
      }
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
        setState(() => _deleting = false);
      }
    }
  }

  /// Opens a management sub-screen and keeps whatever conversation it returns.
  Future<void> _open(Widget screen) async {
    final result = await Navigator.of(context)
        .push<Object?>(MaterialPageRoute<Object?>(builder: (_) => screen));
    if (!mounted) return;
    if (result is CommunityConversation) {
      setState(() => _conversation = result);
    }
    unawaited(_loadCounts());
  }

  void _close() => Navigator.pop(context, CommunityEditResult(_conversation));

  int get _activeInvites => (_invites ?? const <CommunityInvite>[])
      .where(
        (invite) =>
            !invite.isRevoked && !invite.isExpired && !invite.isExhausted,
      )
      .length;

  String _count(int value) =>
      MaterialLocalizations.of(context).formatDecimal(value);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final conversation = _conversation;
    final permissions = communityPermissionCount(conversation);
    final busy = _saving || _deleting;

    Widget row({
      required IconData icon,
      required String title,
      required VoidCallback onPressed,
      String? value,
    }) => AppActionRow(
      leading: AppIcon(icon, color: scheme.onSurfaceVariant),
      title: Text(title),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (value != null)
            Text(value, style: TextStyle(color: scheme.primary)),
          const AppIcon(Icons.navigate_next_rounded),
        ],
      ),
      onPressed: busy ? null : onPressed,
    );

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: IslandAppBar(
          leading: AppBackButton(onPressed: _close),
          title: Text(l10n.communityEditTitle(conversation.type)),
        ),
        body: CommunityContent(
          child: Stack(
            children: [
              ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 24),
                children: [
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 16,
                          children: [
                            _AvatarPicker(
                              conversation: conversation,
                              avatarId: _avatarId,
                              busy: _uploadingAvatar,
                              onPressed: busy || _uploadingAvatar
                                  ? null
                                  : _avatarOptions,
                              tooltip: l10n.communityChangePhoto,
                            ),
                            Expanded(
                              child: AppTextFormField(
                                controller: _titleController,
                                maxLength: 180,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                label: l10n.communityNameLabel(
                                  conversation.type,
                                ),
                                validator: (value) =>
                                    value == null || value.trim().isEmpty
                                    ? l10n.enterName
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        AppTextFormField(
                          controller: _descriptionController,
                          maxLength: 1000,
                          minLines: 2,
                          maxLines: 5,
                          textCapitalization: TextCapitalization.sentences,
                          label: l10n.descriptionOptional,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  shadcn.Card(
                    padding: const EdgeInsets.all(4),
                    child: Column(
                      children: [
                        row(
                          icon: Icons.tune_rounded,
                          title: l10n.communityTypeTitle(conversation.type),
                          value:
                              conversation.visibility ==
                                  CommunityVisibility.public
                              ? l10n.publicVisibility
                              : l10n.privateVisibility,
                          onPressed: () => _open(
                            CommunityTypeScreen(conversation: conversation),
                          ),
                        ),
                        const shadcn.Divider(),
                        row(
                          icon: Icons.vpn_key_outlined,
                          title: l10n.communityPermissions,
                          value:
                              '${_count(permissions.enabled)}/${_count(permissions.total)}',
                          onPressed: () => _open(
                            CommunityPermissionsScreen(
                              conversation: conversation,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  shadcn.Card(
                    padding: const EdgeInsets.all(4),
                    child: Column(
                      children: [
                        row(
                          icon: Icons.link_rounded,
                          title: l10n.communityInviteLinks,
                          value: _invites == null
                              ? null
                              : _count(_activeInvites),
                          onPressed: () => _open(
                            CommunityInvitesScreen(
                              conversationId: conversation.id,
                            ),
                          ),
                        ),
                        const shadcn.Divider(),
                        row(
                          icon: Icons.verified_user_outlined,
                          title: l10n.communityAdministrators,
                          value: _members == null
                              ? null
                              : _count(
                                  _members!
                                      .where(
                                        (member) =>
                                            member.role ==
                                                CommunityMemberRole.owner ||
                                            member.role ==
                                                CommunityMemberRole.admin,
                                      )
                                      .length,
                                ),
                          onPressed: () => _open(
                            CommunityAdminsScreen(conversation: conversation),
                          ),
                        ),
                        const shadcn.Divider(),
                        row(
                          icon: Icons.people_outline_rounded,
                          title: l10n.communityMembersTitle(conversation.type),
                          value: _count(
                            _members?.length ?? conversation.memberCount,
                          ),
                          onPressed: () => _open(
                            CommunityMembersScreen(conversation: conversation),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (conversation.isOwner) ...[
                    const SizedBox(height: 16),
                    shadcn.Card(
                      padding: const EdgeInsets.all(4),
                      child: AppActionRow(
                        leading: AppIcon(
                          Icons.delete_outline_rounded,
                          color: scheme.error,
                        ),
                        title: Text(
                          l10n.communityDeleteAction(conversation.type),
                          style: TextStyle(color: scheme.error),
                        ),
                        onPressed: busy ? null : _delete,
                      ),
                    ),
                  ],
                ],
              ),
              if (busy)
                const Align(
                  alignment: AlignmentDirectional.topCenter,
                  child: shadcn.LinearProgressIndicator(minHeight: 2),
                ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Align(
            heightFactor: 1,
            alignment: AlignmentDirectional.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 10,
                  children: [
                    shadcn.SecondaryButton(
                      onPressed: busy ? null : _close,
                      child: Text(l10n.cancel),
                    ),
                    shadcn.PrimaryButton(
                      onPressed: busy ? null : _save,
                      child: Text(l10n.communitySave),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AvatarPicker extends StatelessWidget {
  const _AvatarPicker({
    required this.conversation,
    required this.avatarId,
    required this.busy,
    required this.onPressed,
    required this.tooltip,
  });

  final CommunityConversation conversation;
  final String? avatarId;
  final bool busy;
  final VoidCallback? onPressed;
  final String tooltip;

  static const _radius = 36.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          onTap: onPressed,
          child: MouseRegion(
            cursor: onPressed == null
                ? SystemMouseCursors.basic
                : SystemMouseCursors.click,
            child: SizedBox.square(
              dimension: _radius * 2,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  avatarId == null
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: AppIcon(
                            Icons.photo_camera_rounded,
                            color: scheme.onPrimary,
                            size: AppIconSize.xl,
                          ),
                        )
                      : ContactAvatar(
                          id: avatarId,
                          radius: _radius,
                          fallback: const SizedBox.shrink(),
                        ),
                  if (busy)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.scrim.withValues(alpha: 0.4),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: SizedBox.square(
                          dimension: 24,
                          child: shadcn.CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        ),
                      ),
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
