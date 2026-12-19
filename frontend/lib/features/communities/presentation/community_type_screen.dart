import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_form_fields.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/async_primary_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/features/communities/presentation/community_strings.dart';
import 'package:university_messenger/features/communities/presentation/community_widgets.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

/// Chooses between a public and a private group or channel and its username.
class CommunityTypeScreen extends ConsumerStatefulWidget {
  const CommunityTypeScreen({required this.conversation, super.key});

  final CommunityConversation conversation;

  @override
  ConsumerState<CommunityTypeScreen> createState() =>
      _CommunityTypeScreenState();
}

class _CommunityTypeScreenState extends ConsumerState<CommunityTypeScreen> {
  final _formKey = GlobalKey<FormState>();
  late CommunityConversation _conversation = widget.conversation;
  late var _visibility = widget.conversation.visibility;
  late final _handleController = TextEditingController(
    text: widget.conversation.handle,
  );
  var _saving = false;

  @override
  void dispose() {
    _handleController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final updated = await ref
          .read(communityApiProvider)
          .updateMetadata(
            conversationId: _conversation.id,
            title: _conversation.title,
            description: null,
            updateDescription: false,
            visibility: _visibility,
            handle: _handleController.text,
          );
      await ref.read(chatRepositoryProvider).refreshConversations();
      if (!mounted) return;
      setState(() => _conversation = updated);
      showCommunityMessage(context, context.l10n.communityDetailsSaved);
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
    final scheme = Theme.of(context).colorScheme;
    Widget option(
      CommunityVisibility value,
      IconData icon,
      String title,
      String help,
    ) => AppActionRow(
      selected: _visibility == value,
      leading: AppIcon(icon, color: scheme.onSurfaceVariant),
      title: Text(title),
      subtitle: Text(help),
      onPressed: () => setState(() => _visibility = value),
    );
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: IslandAppBar(
          leading: AppBackButton(onPressed: _close),
          title: Text(l10n.communityTypeTitle(_conversation.type)),
        ),
        body: CommunityContent(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 36),
              children: [
                shadcn.Card(
                  padding: const EdgeInsets.all(4),
                  child: Column(
                    children: [
                      option(
                        CommunityVisibility.public,
                        Icons.public_rounded,
                        l10n.publicVisibility,
                        l10n.communityTypePublicHelp,
                      ),
                      const shadcn.Divider(),
                      option(
                        CommunityVisibility.private,
                        Icons.lock_outline_rounded,
                        l10n.privateVisibility,
                        l10n.communityTypePrivateHelp,
                      ),
                    ],
                  ),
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
                  description: l10n.communityTypeHandleHelp,
                  validator: (value) {
                    if (_visibility == CommunityVisibility.public &&
                        (value == null || value.trim().isEmpty)) {
                      return l10n.communityHandleRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                AsyncPrimaryButton(
                  onPressed: _save,
                  isLoading: _saving,
                  icon: Icons.save_outlined,
                  label: l10n.communitySave,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
