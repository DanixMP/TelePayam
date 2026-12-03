import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_tabs.dart';
import 'package:university_messenger/core/widgets/inline_error.dart';
import 'package:university_messenger/features/chats/chat_strings.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/features/chats/domain/chat_repository.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

sealed class ChatPick {
  const ChatPick();
}

class PickedFiles extends ChatPick {
  const PickedFiles(this.files);
  final List<XFile> files;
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

Future<ChatPick?> showChatMediaPicker(BuildContext context) =>
    showModalBottomSheet<ChatPick>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (context) {
        final l10n = context.l10n;
        return SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) => SizedBox(
              height: math.min(480.0, constraints.maxHeight * .74),
              child: DefaultTabController(
                length: 4,
                animationDuration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                child: Column(
                  children: [
                    AppSwipeTabs(
                      tabs: [
                        Text(l10n.chatAttachments),
                        Text(l10n.chatGifs),
                        Text(l10n.chatStickers),
                        Text(l10n.chatEmoji),
                      ],
                    ),
                    const Expanded(
                      child: TabBarView(
                        children: [
                          _AttachmentsTab(),
                          _GifsTab(),
                          _StickersTab(),
                          _EmojiTab(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

class _AttachmentsTab extends StatefulWidget {
  const _AttachmentsTab();

  @override
  State<_AttachmentsTab> createState() => _AttachmentsTabState();
}

class _AttachmentsTabState extends State<_AttachmentsTab>
    with AutomaticKeepAliveClientMixin {
  final _files = <XFile>[];
  bool _browsing = false;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  Future<void> _browse({required bool mediaOnly}) async {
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
        ],
      );
      if (!mounted || files.isEmpty) return;
      final paths = _files.map((file) => file.path).toSet();
      final added = files.where((file) => paths.add(file.path)).toList();
      setState(() {
        if (_files.length + added.length > 10) {
          _error = context.l10n.chatAttachmentLimit;
        } else {
          _files.addAll(added);
        }
      });
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.genericError);
    } finally {
      if (mounted) setState(() => _browsing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              AppActionRow(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(l10n.chatBrowseMedia),
                onPressed: _browsing ? null : () => _browse(mediaOnly: true),
              ),
              AppActionRow(
                leading: const Icon(Icons.folder_open_outlined),
                title: Text(l10n.chatBrowseFiles),
                onPressed: _browsing ? null : () => _browse(mediaOnly: false),
              ),
              if (_files.isEmpty)
                AppActionRow(
                  leading: const Icon(Icons.poll_outlined),
                  title: Text(l10n.chatCreatePoll),
                  onPressed: _browsing
                      ? null
                      : () => Navigator.pop(context, const PickedPoll()),
                ),
              if (_error case final error?) InlineError(message: error),
              if (_files.isNotEmpty) const shadcn.Divider(height: 16),
              for (final file in _files)
                AppItemRow(
                  leading: const Icon(Icons.insert_drive_file_outlined),
                  title: Text(
                    file.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: AppIconButton(
                    icon: const Icon(Icons.close),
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
        if (_files.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: shadcn.PrimaryButton(
                onPressed: _browsing
                    ? null
                    : () =>
                          Navigator.pop(context, PickedFiles(List.of(_files))),
                leading: const Icon(Icons.send_outlined, size: 18),
                child: Text(l10n.send),
              ),
            ),
          ),
      ],
    );
  }
}

final _gifsProvider = FutureProvider.autoDispose<GifLibrary>(
  (ref) => ref.watch(chatRepositoryProvider).listGifs(),
);

class _GifsTab extends ConsumerStatefulWidget {
  const _GifsTab();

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
        leading: const Icon(Icons.add_circle_outline),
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
                            maxCrossAxisExtent: 210,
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
                              : () =>
                                    Navigator.pop(context, PickedMedia.gif(id)),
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
              icon: Icon(
                saved ? Icons.bookmark : Icons.bookmark_border,
                size: 20,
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
  const _StickersTab();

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
        leading: const Icon(Icons.add_photo_alternate_outlined),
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
                            maxCrossAxisExtent: 104,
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
                              : () => Navigator.pop(
                                  context,
                                  PickedMedia.sticker(sticker),
                                ),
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
        borderRadius: BorderRadius.circular(13),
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

class _EmojiTab extends StatelessWidget {
  const _EmojiTab();

  static const _emoji = [
    '😀',
    '😂',
    '🥰',
    '😎',
    '🤔',
    '👏',
    '👍',
    '❤️',
    '🎉',
    '📚',
    '✅',
    '🙏',
  ];

  @override
  Widget build(BuildContext context) => GridView.builder(
    padding: const EdgeInsets.all(16),
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 64,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
    ),
    itemCount: _emoji.length,
    itemBuilder: (_, index) => shadcn.GhostButton(
      density: shadcn.ButtonDensity.compact,
      onPressed: () => Navigator.pop(context, PickedEmoji(_emoji[index])),
      child: Text(_emoji[index], style: const TextStyle(fontSize: 26)),
    ),
  );
}
