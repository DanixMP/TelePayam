import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/app_font.dart';
import 'package:university_messenger/app/theme/app_theme.dart';
import 'package:university_messenger/app/theme/app_tokens.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';
import 'package:university_messenger/core/media/media_client.dart';
import 'package:university_messenger/core/media/playback.dart';
import 'package:university_messenger/core/storage/media_cache.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

Future<void> openMediaViewer(
  BuildContext context, {
  required MediaClient client,
  required String mediaId,
  required String title,
  MediaResource? resource,
  Uint8List? imageBytes,
  String? cacheCategory,
  Object? heroTag,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      fullscreenDialog: true,
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 280),
      reverseTransitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
        child: child,
      ),
      pageBuilder: (_, animation, _) => _MediaViewer(
        title: title,
        client: client,
        mediaId: mediaId,
        resource: resource,
        imageBytes: imageBytes,
        cacheCategory: cacheCategory,
        heroTag: heroTag,
        scale: animation.drive(
          Tween(
            begin: reduceMotion ? 1.0 : 0.92,
            end: 1.0,
          ).chain(CurveTween(curve: Curves.easeOutCubic)),
        ),
      ),
    ),
  );
}

class _MediaViewer extends StatefulWidget {
  final Object? heroTag;
  const _MediaViewer({
    this.heroTag,
    required this.title,
    required this.client,
    required this.mediaId,
    required this.resource,
    required this.imageBytes,
    required this.cacheCategory,
    required this.scale,
  });

  final String title;
  final MediaClient client;
  final String mediaId;
  final MediaResource? resource;
  final Uint8List? imageBytes;
  final String? cacheCategory;
  final Animation<double> scale;

  @override
  State<_MediaViewer> createState() => _MediaViewerState();
}

class _MediaViewerState extends State<_MediaViewer> {
  Future<Uint8List>? _download;
  Future<Uint8List>? _image;

  Future<Uint8List> _loadBytes() => _download ??= _fetchBytes();

  Future<Uint8List> _fetchBytes() async {
    try {
      final resource = widget.resource;
      return widget.imageBytes ??
          await widget.client.download(
            widget.mediaId,
            category: resource == null
                ? widget.cacheCategory
                : MediaCacheKinds.fromMetadata(
                    kind: resource.kind,
                    mime: resource.mime,
                  ),
          );
    } catch (_) {
      _download = null;
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final preset =
        Theme.of(context).extension<AppTokens>()?.preset ??
        ThemePreset.basicBlue;
    final font = AppFont.fromFamily(
      Theme.of(context).textTheme.bodyMedium?.fontFamily,
    );
    final theme = AppTheme.material(preset, Brightness.dark, font: font);
    final l10n = context.l10n;
    return Theme(
      data: theme.copyWith(
        scaffoldBackgroundColor: Color.lerp(
          theme.colorScheme.surface,
          Colors.black,
          0.6,
        ),
      ),
      child: shadcn.Theme(
        data: AppTheme.design(preset, Brightness.dark, font: font),
        child: ScaffoldMessenger(
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  Navigator.of(context).maybePop(),
            },
            child: Focus(
              autofocus: true,
              child: Scaffold(
                appBar: IslandAppBar(
                  leading: AppIconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: l10n.close,
                    icon: const AppIcon(Icons.close_rounded),
                  ),
                  title: Text(widget.title),
                  actions: [
                    MediaDownloadButton(
                      client: widget.client,
                      mediaId: widget.mediaId,
                      resource: widget.resource,
                      loadBytes: _loadBytes,
                    ),
                  ],
                ),
                body: SafeArea(
                  top: false,
                  child: ScaleTransition(
                    scale: widget.scale,
                    child: Builder(builder: _buildContent),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final media = widget.resource;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    if (media == null || media.isImage) {
      if (widget.imageBytes case final bytes?) {
        return _ZoomableImage(
          bytes: bytes,
          label: widget.title,
          heroTag: widget.heroTag,
        );
      }
      return FutureBuilder(
        future: _image ??= _loadBytes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: shadcn.CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      localizedMediaError(
                        l10n,
                        snapshot.error!,
                        l10n.mediaImageUnavailable,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    shadcn.GhostButton(
                      onPressed: () => setState(() => _image = null),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
              ),
            );
          }
          return _ZoomableImage(bytes: snapshot.data!, label: widget.title);
        },
      );
    }
    if (media.isPlayable) {
      return MediaPlayback(loadBytes: _loadBytes, mime: media.mime);
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(mediaKindIcon(media.kind), size: AppIconSize.display),
              const SizedBox(height: 16),
              SelectableText(
                widget.title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              Text(
                formatMediaSize(l10n, media.size),
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZoomableImage extends StatefulWidget {
  final Object? heroTag;
  const _ZoomableImage({this.heroTag, required this.bytes, required this.label});

  final Uint8List bytes;
  final String label;

  @override
  State<_ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<_ZoomableImage> {
  final _zoom = TransformationController();

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  void _toggleZoom(Size viewport) {
    if (_zoom.value.getMaxScaleOnAxis() > 1.01) {
      _zoom.value = Matrix4.identity();
    } else {
      _zoom.value = Matrix4.diagonal3Values(2, 2, 1)
        ..setTranslationRaw(-viewport.width / 2, -viewport.height / 2, 0);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onDoubleTap: () => _toggleZoom(constraints.biggest),
          child: InteractiveViewer(
            transformationController: _zoom,
            maxScale: 5,
            child: SizedBox.expand(
              child: HeroMode(
                enabled: widget.heroTag != null,
                child: Hero(
                  tag: widget.heroTag ?? widget,
                  child: Image.memory(
                widget.bytes,
                fit: BoxFit.contain,
                semanticLabel: widget.label,
                errorBuilder: (context, _, _) => Center(
                  child: Text(
                    context.l10n.mediaImageUnavailable,
                    textAlign: TextAlign.center,
                  ),
                ),
                ),
              ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          bottom: 12,
          end: 12,
          child: ValueListenableBuilder(
            valueListenable: _zoom,
            builder: (context, matrix, _) {
              final zoomed = matrix.getMaxScaleOnAxis() > 1.01;
              return ToolbarAction(
                child: AppIconButton(
                  onPressed: () => _toggleZoom(constraints.biggest),
                  tooltip: zoomed
                      ? context.l10n.mediaResetZoom
                      : context.l10n.mediaZoomIn,
                  icon: AppIcon(
                    zoomed ? Icons.fit_screen_rounded : Icons.zoom_in_rounded,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

class MediaDownloadButton extends StatefulWidget {
  const MediaDownloadButton({
    required this.client,
    required this.mediaId,
    this.resource,
    this.loadBytes,
    super.key,
  });

  final MediaClient client;
  final String mediaId;
  final MediaResource? resource;
  final Future<Uint8List> Function()? loadBytes;

  @override
  State<MediaDownloadButton> createState() => _MediaDownloadButtonState();
}

class _MediaDownloadButtonState extends State<MediaDownloadButton> {
  var _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final id = widget.mediaId;
      final client = widget.client;
      final resource = widget.resource;
      final fallbackName = '${context.l10n.attachment}-$id';
      final bytes = await widget.loadBytes?.call();
      final path = await client.save(
        id,
        resource: resource,
        bytes: bytes,
        fallbackName: fallbackName,
      );
      if (mounted && path != null) {
        _showFeedback(context.l10n.mediaSavedTo('\u2068$path\u2069'));
      }
    } catch (error) {
      if (mounted) {
        final l10n = context.l10n;
        _showFeedback(localizedMediaError(l10n, error, l10n.mediaSaveFailed));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => AppIconButton(
    onPressed: _saving ? null : _save,
    tooltip: context.l10n.download,
    icon: _saving
        ? const SizedBox.square(
            dimension: 20,
            child: shadcn.CircularProgressIndicator(strokeWidth: 2),
          )
        : const AppIcon(Icons.download_outlined),
  );
}

IconData mediaKindIcon(String kind) => switch (kind) {
  'video' => Icons.play_circle_outline_rounded,
  'voice' || 'audio' => Icons.graphic_eq_rounded,
  'document' => Icons.picture_as_pdf_outlined,
  _ => Icons.insert_drive_file_outlined,
};

String formatMediaSize(AppLocalizations l10n, int bytes) {
  if (bytes < 1024) {
    return l10n.mediaBytes(
      NumberFormat.decimalPattern(l10n.localeName).format(bytes),
    );
  }
  final decimal = NumberFormat.decimalPatternDigits(
    locale: l10n.localeName,
    decimalDigits: 1,
  );
  if (bytes < 1024 * 1024) {
    return l10n.mediaKilobytes(decimal.format(bytes / 1024));
  }
  return l10n.mediaMegabytes(decimal.format(bytes / (1024 * 1024)));
}
