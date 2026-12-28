import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/inline_error.dart';
import 'package:university_messenger/features/chats/chat_strings.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/features/chats/domain/chat_repository.dart';
import 'package:university_messenger/features/chats/presentation/attachment_preview.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

sealed class ChatPick {
  const ChatPick();
}

class PickedFiles extends ChatPick {
  const PickedFiles(this.files, {this.caption = ''});
  final List<XFile> files;
  final String caption;
}

class PickedEmoji extends ChatPick {
  const PickedEmoji(this.emoji);
  final String emoji;
}

class PickedMedia extends ChatPick {
  const PickedMedia.gif(this.mediaId) : stickerId = null;
  PickedMedia.sticker(ChatSticker sticker)
    : mediaId = sticker.mediaId,
      stickerId = sticker.id;

  final String mediaId;
  final String? stickerId;
}

class PickedPoll extends ChatPick {
  const PickedPoll();
}

/// The attachment menu opened by the paperclip in the composer: a row of
/// round shortcuts (media, file, poll) with the staged files below.
Future<ChatPick?> showChatMediaPicker(
  BuildContext context, {
  String caption = '',
}) => showModalBottomSheet<ChatPick>(
  context: context,
  useRootNavigator: true,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: true,
  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : null,
  constraints: const BoxConstraints(maxWidth: 560),
  builder: (context) => Padding(
    // Keeps the caption field above the on-screen keyboard.
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(top: false, child: _AttachmentsSheet(caption: caption)),
  ),
);

class _AttachmentsSheet extends StatefulWidget {
  const _AttachmentsSheet({required this.caption});

  /// Text already typed in the composer; it starts out as the caption.
  final String caption;

  @override
  State<_AttachmentsSheet> createState() => _AttachmentsSheetState();
}

class _AttachmentsSheetState extends State<_AttachmentsSheet> {
  static const _mediaColor = Color(0xFF9B59E8);
  static const _musicColor = Color(0xFF2BB673);
  static const _fileColor = Color(0xFF3D9BE9);
  static const _pollColor = Color(0xFFF39C34);

  final _files = <XFile>[];
  late final _caption = TextEditingController(text: widget.caption);
  bool _browsing = false;
  String? _error;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _preview() async {
    final result = await openAttachmentPreview(
      context,
      files: List.of(_files),
      caption: _caption.text,
    );
    if (result == null || !mounted) return;
    if (result.send) {
      Navigator.pop(
        context,
        PickedFiles(result.files, caption: result.caption),
      );
      return;
    }
    _caption.text = result.caption;
    setState(() {
      _files
        ..clear()
        ..addAll(result.files);
    });
  }

  Future<void> _browse({
    required bool mediaOnly,
    bool musicOnly = false,
  }) async {
    if (_browsing) return;
    setState(() {
      _browsing = true;
      _error = null;
    });
    try {
      final files = await openFiles(
        acceptedTypeGroups: [
          if (mediaOnly)
            const XTypeGroup(
              extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif', 'mp4', 'webm'],
              mimeTypes: [
                'image/jpeg',
                'image/png',
                'image/webp',
                'image/gif',
                'video/mp4',
                'video/webm',
              ],
              uniformTypeIdentifiers: [
                'public.jpeg',
                'public.png',
                'org.webmproject.webp',
                'com.compuserve.gif',
                'public.mpeg-4',
                'org.webmproject.webm',
              ],
            ),
          if (musicOnly)
            const XTypeGroup(
              extensions: ['mp3', 'm4a', 'ogg', 'oga', 'opus'],
              mimeTypes: ['audio/mpeg', 'audio/mp4', 'audio/ogg'],
              uniformTypeIdentifiers: [
                'public.mp3',
                'public.mpeg-4-audio',
                'public.audio',
                'org.xiph.ogg',
              ],
            ),
        ],
      );
      if (!mounted || files.isEmpty) return;
      final paths = _files.map((file) => file.path).toSet();
      final added = files.where((file) => paths.add(file.path)).toList();
      if (_files.length + added.length > 10) {
        setState(() => _error = context.l10n.chatAttachmentLimit);
        return;
      }
      setState(() => _files.addAll(added));
      // Photos and videos go straight to the preview page.
      if (added.any(isVisualFile)) await _preview();
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.genericError);
    } finally {
      if (mounted) setState(() => _browsing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: _AttachTile(
                  icon: Icons.photo_library_rounded,
                  color: _mediaColor,
                  label: l10n.chatBrowseMedia,
                  onPressed: _browsing ? null : () => _browse(mediaOnly: true),
                ),
              ),
              Flexible(
                child: _AttachTile(
                  icon: Icons.library_music_rounded,
                  color: _musicColor,
                  label: l10n.chatBrowseMusic,
                  onPressed: _browsing
                      ? null
                      : () => _browse(mediaOnly: false, musicOnly: true),
                ),
              ),
              Flexible(
                child: _AttachTile(
                  icon: Icons.insert_drive_file_rounded,
                  color: _fileColor,
                  label: l10n.chatBrowseFiles,
                  onPressed: _browsing ? null : () => _browse(mediaOnly: false),
                ),
              ),
              if (_files.isEmpty)
                Flexible(
                  child: _AttachTile(
                    icon: Icons.poll_rounded,
                    color: _pollColor,
                    label: l10n.chatCreatePoll,
                    onPressed: _browsing
                        ? null
                        : () => Navigator.pop(context, const PickedPoll()),
                  ),
                ),
            ],
          ),
        ),
        if (_error case final error?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: InlineError(message: error),
          ),
        if (_files.isNotEmpty) ...[
          const shadcn.Divider(height: 8),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              children: [
                for (final file in _files)
                  AppItemRow(
                    leading: const AppIcon(Icons.insert_drive_file_outlined),
                    title: Text(
                      file.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: AppIconButton(
                      icon: const AppIcon(Icons.close),
                      tooltip: l10n.chatRemoveAttachment(
                        '\u2068${file.name}\u2069',
                      ),
                      onPressed: _browsing
                          ? null
                          : () => setState(() {
                              _files.remove(file);
                              _error = null;
                            }),
                    ),
                  ),
              ],
            ),
          ),
          // Photos and videos get their caption on the preview page.
          if (!_files.any(isVisualFile))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: TextField(
                key: const ValueKey('attachment-caption'),
                controller: _caption,
                minLines: 1,
                maxLines: 4,
                maxLength: 20000,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: Localizations.localeOf(context).languageCode == 'fa'
                      ? 'افزودن کپشن…'
                      : 'Add a caption…',
                  counterText: '',
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 12),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: shadcn.PrimaryButton(
                onPressed: _browsing
                    ? null
                    : _files.any(isVisualFile)
                    ? _preview
                    : () => Navigator.pop(
                        context,
                        PickedFiles(List.of(_files), caption: _caption.text),
                      ),
                leading: const AppIcon(
                  Icons.send_rounded,
                  size: AppIconSize.md,
                ),
                child: Text(l10n.send),
              ),
            ),
          ),
        ] else
          const SizedBox(height: 8),
      ],
    );
  }
}

class _AttachTile extends StatelessWidget {
  const _AttachTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return SizedBox(
      width: 104,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        excludeSemantics: true,
        onTap: onPressed,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: onPressed,
          child: Opacity(
            opacity: enabled ? 1 : .5,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color.lerp(color, Colors.white, .18)!, color],
                      ),
                    ),
                    child: AppIcon(
                      icon,
                      color: Colors.white,
                      size: AppIconSize.lg,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium,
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

/// The inline panel that replaces the keyboard when the smiley button in the
/// composer is toggled: emoji, GIFs and stickers behind a bottom tab strip.
///
/// Picks are reported through [onPick] and the panel stays open so several
/// emoji or stickers can be sent in a row.
class ChatMediaPanel extends StatefulWidget {
  const ChatMediaPanel({
    required this.onPick,
    required this.onBackspace,
    this.emojiOnly = false,
    this.initialIndex = 0,
    this.onTabChanged,
    super.key,
  });

  final ValueChanged<ChatPick> onPick;
  final VoidCallback onBackspace;

  /// Only the emoji tab, used while a message is being edited.
  final bool emojiOnly;
  final int initialIndex;
  final ValueChanged<int>? onTabChanged;

  @override
  State<ChatMediaPanel> createState() => _ChatMediaPanelState();
}

class _ChatMediaPanelState extends State<ChatMediaPanel>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: widget.emojiOnly ? 1 : 3,
    initialIndex: widget.emojiOnly
        ? 0
        : widget.initialIndex.clamp(0, 2).toInt(),
    vsync: this,
  );

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) widget.onTabChanged?.call(_tabs.index);
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final tabs = [
      (Icons.emoji_emotions_outlined, l10n.chatEmoji),
      if (!widget.emojiOnly) (Icons.gif_box_outlined, l10n.chatGifs),
      if (!widget.emojiOnly) (Icons.sticky_note_2_outlined, l10n.chatStickers),
    ];
    return Column(
      children: [
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _EmojiTab(onPick: widget.onPick),
              if (!widget.emojiOnly) ...[
                _GifsTab(onPick: widget.onPick),
                _StickersTab(onPick: widget.onPick),
              ],
            ],
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: scheme.outlineVariant, width: .5),
            ),
          ),
          child: ListenableBuilder(
            listenable: _tabs,
            builder: (context, _) => Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 2, 8, 2),
              child: Row(
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    _PanelTabButton(
                      icon: tabs[i].$1,
                      tooltip: tabs[i].$2,
                      selected: _tabs.index == i,
                      onPressed: () => _tabs.animateTo(i),
                    ),
                  const Spacer(),
                  if (_tabs.index == 0)
                    _BackspaceButton(
                      tooltip: l10n.delete,
                      onPressed: widget.onBackspace,
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PanelTabButton extends StatelessWidget {
  const _PanelTabButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        selected: selected,
        label: tooltip,
        excludeSemantics: true,
        onTap: onPressed,
        child: InkResponse(
          onTap: onPressed,
          radius: 24,
          child: Container(
            width: 56,
            height: 40,
            margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            decoration: BoxDecoration(
              color: selected
                  ? scheme.primary.withValues(alpha: .14)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.surface),
            ),
            child: AppIcon(
              icon,
              size: AppIconSize.lg,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// Backspace that keeps deleting while it is held down.
class _BackspaceButton extends StatefulWidget {
  const _BackspaceButton({required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  @override
  State<_BackspaceButton> createState() => _BackspaceButtonState();
}

class _BackspaceButtonState extends State<_BackspaceButton> {
  Timer? _delay;
  Timer? _repeat;

  void _start() {
    _stop();
    widget.onPressed();
    _delay = Timer(const Duration(milliseconds: 380), () {
      _repeat = Timer.periodic(
        const Duration(milliseconds: 55),
        (_) => widget.onPressed(),
      );
    });
  }

  void _stop() {
    _delay?.cancel();
    _repeat?.cancel();
    _delay = null;
    _repeat = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Tooltip(
    message: widget.tooltip,
    child: Semantics(
      button: true,
      label: widget.tooltip,
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _start(),
        onPointerUp: (_) => _stop(),
        onPointerCancel: (_) => _stop(),
        child: SizedBox(
          width: 56,
          height: 48,
          child: AppIcon(
            Icons.backspace_outlined,
            size: AppIconSize.lg,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    ),
  );
}

final _gifsProvider = FutureProvider.autoDispose<GifLibrary>(
  (ref) => ref.watch(chatRepositoryProvider).listGifs(),
);

class _GifsTab extends ConsumerStatefulWidget {
  const _GifsTab({required this.onPick});

  final ValueChanged<ChatPick> onPick;

  @override
  ConsumerState<_GifsTab> createState() => _GifsTabState();
}

class _GifsTabState extends ConsumerState<_GifsTab>
    with AutomaticKeepAliveClientMixin {
  bool _saving = false;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  Future<void> _update(Future<void> Function() change, String fallback) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await change();
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = localizedMediaError(context.l10n, error, fallback),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setSaved(String mediaId, bool saved) async {
    await ref.read(chatRepositoryProvider).setGifSaved(mediaId, saved);
    if (mounted) ref.invalidate(_gifsProvider);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final library = ref.watch(_gifsProvider);
    final busy = _saving || library.isLoading;
    return _LibraryPage(
      action: AppActionRow(
        leading: const AppIcon(Icons.add_circle_outline),
        title: Text(l10n.chatAddGif),
        onPressed: _saving
            ? null
            : () => _update(() async {
                final file = await openFile(
                  acceptedTypeGroups: const [
                    XTypeGroup(
                      extensions: ['gif'],
                      mimeTypes: ['image/gif'],
                      uniformTypeIdentifiers: ['com.compuserve.gif'],
                    ),
                  ],
                );
                if (!mounted || file == null) return;
                final media = await ref.read(mediaClientProvider).upload(file);
                if (mounted) await _setSaved(media.id, true);
              }, l10n.chatGifSaveFailed),
      ),
      busy: _saving,
      error: _error,
      child: library.when(
        loading: _libraryLoading,
        error: (_, _) => _LibraryError(
          message: l10n.chatGifLoadError,
          onRetry: () => ref.invalidate(_gifsProvider),
        ),
        data: (items) {
          final featured = items.featured
              .where((id) => !items.saved.contains(id))
              .toList();
          if (items.saved.isEmpty && featured.isEmpty) {
            return Center(child: Text(l10n.chatNoGifs));
          }
          return CustomScrollView(
            slivers: [
              for (final (title, ids, saved) in [
                (l10n.chatSavedGifs, items.saved, true),
                (l10n.chatFeaturedGifs, featured, false),
              ])
                if (ids.isNotEmpty) ...[
                  _sectionTitle(context, title),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    sliver: SliverGrid.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 150,
                            childAspectRatio: 1.55,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                          ),
                      itemCount: ids.length,
                      itemBuilder: (context, index) {
                        final id = ids[index];
                        return _GifTile(
                          mediaId: id,
                          saved: saved,
                          onSend: busy
                              ? null
                              : () => widget.onPick(PickedMedia.gif(id)),
                          onSave: busy
                              ? null
                              : () => _update(
                                  () => _setSaved(id, !saved),
                                  saved
                                      ? l10n.chatGifRemoveFailed
                                      : l10n.chatGifSaveFailed,
                                ),
                        );
                      },
                    ),
                  ),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _GifTile extends StatelessWidget {
  const _GifTile({
    required this.mediaId,
    required this.saved,
    this.onSend,
    this.onSave,
  });

  final String mediaId;
  final bool saved;
  final VoidCallback? onSend;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        _MediaTile(
          mediaId: mediaId,
          label: l10n.chatSendGif,
          fit: BoxFit.cover,
          errorIcon: Icons.gif_box_outlined,
          onSend: onSend,
        ),
        PositionedDirectional(
          top: 4,
          end: 4,
          child: Material(
            shape: const CircleBorder(),
            color: colors.surface,
            child: AppIconButton(
              icon: AppIcon(
                saved ? Icons.bookmark : Icons.bookmark_border,
                size: AppIconSize.md,
              ),
              tooltip: saved ? l10n.chatRemoveSavedGif : l10n.chatSaveGif,
              onPressed: onSave,
            ),
          ),
        ),
      ],
    );
  }
}

typedef _StickerLibrary = ({
  List<ChatSticker> favorites,
  List<ChatSticker> recent,
  List<ChatStickerPack> packs,
});

final _stickersProvider = FutureProvider.autoDispose<_StickerLibrary>((
  ref,
) async {
  final repository = ref.watch(chatRepositoryProvider);
  final (favorites, recent, packs) = await (
    repository.listFavoriteStickers(),
    repository.listRecentStickers(),
    repository.listStickerPacks(),
  ).wait;
  return (favorites: favorites, recent: recent, packs: packs);
});

class _StickersTab extends ConsumerStatefulWidget {
  const _StickersTab({required this.onPick});

  final ValueChanged<ChatPick> onPick;

  @override
  ConsumerState<_StickersTab> createState() => _StickersTabState();
}

class _StickersTabState extends ConsumerState<_StickersTab>
    with AutomaticKeepAliveClientMixin {
  bool _uploading = false;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  Future<void> _upload() async {
    if (_uploading) return;
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            extensions: ['png', 'webp', 'jpg', 'jpeg'],
            mimeTypes: ['image/png', 'image/webp', 'image/jpeg'],
            uniformTypeIdentifiers: [
              'public.png',
              'org.webmproject.webp',
              'public.jpeg',
            ],
          ),
        ],
      );
      if (!mounted || file == null) return;
      final media = await ref.read(mediaClientProvider).upload(file);
      if (!mounted) return;
      await ref.read(chatRepositoryProvider).addSticker(media.id);
      if (mounted) ref.invalidate(_stickersProvider);
    } catch (error) {
      if (!mounted) return;
      final l10n = context.l10n;
      setState(
        () => _error = localizedMediaError(
          l10n,
          error,
          l10n.chatStickerUploadFailed,
        ),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    return _LibraryPage(
      action: AppActionRow(
        leading: const AppIcon(Icons.add_photo_alternate_outlined),
        title: Text(l10n.chatAddSticker),
        onPressed: _uploading ? null : _upload,
      ),
      busy: _uploading,
      error: _error,
      child: ref
          .watch(_stickersProvider)
          .when(
            loading: _libraryLoading,
            error: (_, _) => _LibraryError(
              message: l10n.chatStickerLoadError,
              onRetry: () => ref.invalidate(_stickersProvider),
            ),
            data: (library) {
              final seen = <String>{};
              final sections = <Widget>[];
              for (final (title, items) in [
                (l10n.chatStickerFavorites, library.favorites),
                (l10n.chatStickerRecents, library.recent),
                for (final pack in library.packs)
                  (stickerPackTitle(l10n, pack), pack.stickers),
              ]) {
                final stickers = items
                    .where((sticker) => seen.add(sticker.id))
                    .toList();
                if (stickers.isEmpty) continue;
                sections.add(_sectionTitle(context, title));
                sections.add(
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    sliver: SliverGrid.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 84,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                          ),
                      itemCount: stickers.length,
                      itemBuilder: (context, index) {
                        final sticker = stickers[index];
                        return _MediaTile(
                          mediaId: sticker.mediaId,
                          label: l10n.chatSendSticker,
                          onSend: _uploading
                              ? null
                              : () =>
                                    widget.onPick(PickedMedia.sticker(sticker)),
                        );
                      },
                    ),
                  ),
                );
              }
              return sections.isEmpty
                  ? Center(child: Text(l10n.chatNoStickers))
                  : CustomScrollView(slivers: sections);
            },
          ),
    );
  }
}

class _MediaTile extends StatelessWidget {
  const _MediaTile({
    required this.mediaId,
    required this.label,
    this.onSend,
    this.fit = BoxFit.contain,
    this.errorIcon = Icons.broken_image_outlined,
  });

  final String mediaId;
  final String label;
  final BoxFit fit;
  final IconData errorIcon;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: shadcn.Button(
      style: const shadcn.ButtonStyle.outline().withPadding(
        padding: EdgeInsets.zero,
      ),
      onPressed: onSend,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: SizedBox.expand(
          child: MediaThumbnail(mediaId, fit: fit, decodeErrorIcon: errorIcon),
        ),
      ),
    ),
  );
}

Widget _sectionTitle(BuildContext context, String title) => SliverToBoxAdapter(
  child: Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleSmall),
    ),
  ),
);

Widget _libraryLoading() =>
    const Center(child: shadcn.CircularProgressIndicator());

class _LibraryPage extends StatelessWidget {
  const _LibraryPage({
    required this.action,
    required this.busy,
    required this.error,
    required this.child,
  });

  final Widget action;
  final bool busy;
  final String? error;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: action,
      ),
      if (busy) const shadcn.LinearProgressIndicator(minHeight: 2),
      Expanded(
        child: error == null
            ? child
            : Column(
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: InlineError(message: error!),
                    ),
                  ),
                  Expanded(child: child),
                ],
              ),
      ),
    ],
  );
}

class _LibraryError extends StatelessWidget {
  const _LibraryError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      InlineError(message: message),
      const SizedBox(height: 8),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: shadcn.OutlineButton(
          onPressed: onRetry,
          child: Text(context.l10n.retry),
        ),
      ),
    ],
  );
}

/// Most recently used emoji, newest first. Lives for the app session.
final List<String> _recentEmoji = [];

const _emojiGroups = <String>[
  '😀 😃 😄 😁 😆 😅 😂 🤣 🥲 ☺️ 😊 😇 🙂 🙃 😉 😌 😍 🥰 😘 😗 😙 😚 😋 😛 😝 😜 🤪 🤨 🧐 🤓 😎 🥸 🤩 🥳 😏 😒 😞 😔 😟 😕 🙁 ☹️ 😣 😖 😫 😩 🥺 😢 😭 😤 😠 😡 🤬 🤯 😳 🥵 🥶 😱 😨 😰 😥 😓 🤗 🤔 🫡 🤭 🤫 🤥 😶 😐 😑 😬 🙄 😯 😦 😧 😮 😲 🥱 😴 🤤 😪 😵 🤐 🥴 🤢 🤮 🤧 😷 🤒 🤕',
  '👍 👎 👌 🤌 🤏 ✌️ 🤞 🤟 🤘 🤙 👈 👉 👆 👇 ☝️ ✋ 🤚 🖐️ 🖖 👋 🤝 👏 🙌 👐 🤲 🙏 ✍️ 💪 🫶 🫰',
  '❤️ 🧡 💛 💚 💙 💜 🖤 🤍 🤎 💔 ❣️ 💕 💞 💓 💗 💖 💘 💝 💯 ✨ ⭐ 🌟 🔥 💥 💫 🎉 🎊 🎈 🎁 🏆 🥇',
  '🐶 🐱 🐭 🐹 🐰 🦊 🐻 🐼 🐨 🐯 🦁 🐮 🐷 🐸 🐵 🙈 🙉 🙊 🐔 🐧 🐦 🦆 🦉 🐴 🦄 🐝 🦋 🐢 🐙 🐬 🐳 🌸 🌹 🌻 🌼 🌲 🍀 🌈 ☀️ 🌙 ⛅ ☁️ ⚡ ❄️ 🌊',
  '🍎 🍊 🍋 🍌 🍉 🍇 🍓 🍒 🍑 🥭 🍍 🥝 🍅 🥑 🌽 🥕 🍞 🧀 🍕 🍔 🍟 🌭 🥪 🌮 🍜 🍣 🍰 🎂 🍫 🍿 ☕ 🍵 🥤 🍺',
  '📚 📖 📝 ✏️ 📌 📎 📅 💡 💻 📱 🎧 🎮 📷 🎬 🎵 🎶 🔔 🔒 🔑 ⏰ ⌛ 📦 🚀 ✈️ 🚗 🏠 🎓 🏫',
  '✅ ❌ ❗ ❓ ⚠️ ✔️ ➕ ➖ ➡️ ⬅️ ⬆️ ⬇️ 🔄 💬 💭 👀 🆗 🆕 🔝 ❇️ ♻️ ☑️',
];

class _EmojiTab extends StatefulWidget {
  const _EmojiTab({required this.onPick});

  final ValueChanged<ChatPick> onPick;

  @override
  State<_EmojiTab> createState() => _EmojiTabState();
}

class _EmojiTabState extends State<_EmojiTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  void _pick(String emoji) {
    setState(() {
      _recentEmoji
        ..remove(emoji)
        ..insert(0, emoji);
      if (_recentEmoji.length > 16)
        _recentEmoji.removeRange(16, _recentEmoji.length);
    });
    widget.onPick(PickedEmoji(emoji));
  }

  Widget _grid(List<String> items) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    sliver: SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 46,
        mainAxisExtent: 46,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final emoji = items[index];
        return Semantics(
          button: true,
          label: emoji,
          excludeSemantics: true,
          onTap: () => _pick(emoji),
          child: InkResponse(
            onTap: () => _pick(emoji),
            radius: 22,
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 26)),
            ),
          ),
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return CustomScrollView(
      slivers: [
        const SliverPadding(padding: EdgeInsets.only(top: 6)),
        if (_recentEmoji.isNotEmpty) ...[
          _grid(List.of(_recentEmoji)),
          const SliverToBoxAdapter(child: Divider(height: 16)),
        ],
        for (final group in _emojiGroups) _grid(group.split(' ')),
        const SliverPadding(padding: EdgeInsets.only(bottom: 8)),
      ],
    );
  }
}
