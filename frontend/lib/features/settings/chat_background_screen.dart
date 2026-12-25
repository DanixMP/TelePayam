import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/app/theme/chat_background.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/inline_error.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/settings/chat_background_carousel.dart';
import 'package:university_messenger/features/settings/chat_preview.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class ChatBackgroundScreen extends ConsumerStatefulWidget {
  const ChatBackgroundScreen({super.key});

  static const segment = 'background';
  static const path = '/settings/appearance/$segment';

  @override
  ConsumerState<ChatBackgroundScreen> createState() =>
      _ChatBackgroundScreenState();
}

class _ChatBackgroundScreenState extends ConsumerState<ChatBackgroundScreen> {
  static const _maxImageBytes = 25 * 1024 * 1024;

  bool _saving = false;
  String? _error;

  Future<void> _save(
    Future<void> Function() update, {
    String? errorMessage,
  }) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await update();
    } catch (_) {
      if (mounted) {
        setState(() => _error = errorMessage ?? context.l10n.settingsSaveError);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _select(ChatBackground background) => _save(
    () => ref.read(settingsControllerProvider).setChatBackground(background),
  );

  Future<void> _pickCustom() async {
    if (_saving) return;
    final l10n = context.l10n;
    final XFile? file;
    try {
      file = await openFile(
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
    } catch (_) {
      if (mounted) {
        setState(() => _error = l10n.customBackgroundError);
      }
      return;
    }
    if (!mounted || file == null) return;
    final selectedFile = file;
    await _save(() async {
      final length = await selectedFile.length();
      if (length <= 0 || length > _maxImageBytes) {
        throw const FormatException('Unsupported image size.');
      }
      final bytes = await selectedFile.readAsBytes();
      await ref.read(chatBackgroundStoreProvider).saveCustom(bytes);
      ref.invalidate(customChatBackgroundProvider);
      await ref.read(customChatBackgroundProvider.future);
      await ref
          .read(settingsControllerProvider)
          .setChatBackground(ChatBackground.custom);
    }, errorMessage: l10n.customBackgroundError);
  }

  Future<void> _removeCustom() => _save(() async {
    final settings = ref.read(settingsControllerProvider);
    if (settings.chatBackground == ChatBackground.custom) {
      await settings.setChatBackground(ChatBackground.plain);
    }
    await ref.read(chatBackgroundStoreProvider).removeCustom();
    ref.invalidate(customChatBackgroundProvider);
  });

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final customBytes = ref.watch(customChatBackgroundProvider).valueOrNull;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: IslandAppBar(title: Text(l10n.chatBackground)),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                if (_error case final error?) ...[
                  InlineError(message: error),
                  const SizedBox(height: 16),
                ],
                Semantics(
                  header: true,
                  child: Text(
                    l10n.chatPreview,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: const ChatPreview(),
                  ),
                ),
                const SizedBox(height: 24),
                ChatBackgroundCarousel(
                  selected: settings.chatBackground,
                  customBytes: customBytes,
                  onSelected: _select,
                ),
                const SizedBox(height: 16),
                shadcn.Card(
                  theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppActionRow(
                        leading: const AppIcon(
                          shadcn.LucideIcons.imagePlus,
                          size: AppIconSize.md,
                        ),
                        title: Text(l10n.chooseCustomBackground),
                        onPressed: _saving ? null : _pickCustom,
                      ),
                      if (customBytes != null)
                        AppActionRow(
                          leading: const AppIcon(
                            shadcn.LucideIcons.trash2,
                            size: AppIconSize.md,
                          ),
                          title: Text(l10n.removeCustomBackground),
                          onPressed: _saving ? null : _removeCustom,
                        ),
                    ],
                  ),
                ),
                if (_saving) ...[
                  const SizedBox(height: 12),
                  const shadcn.LinearProgressIndicator(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
