import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/media/audio_player_ui.dart';
import 'package:university_messenger/core/media/media_client.dart';
import 'package:university_messenger/core/media/media_viewer.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class AuthenticatedMediaTile extends ConsumerStatefulWidget {
  const AuthenticatedMediaTile({
    required this.mediaId,
    this.label,
    this.compact = false,
    super.key,
  });

  final String mediaId;
  final String? label;
  final bool compact;

  @override
  ConsumerState<AuthenticatedMediaTile> createState() =>
      _AuthenticatedMediaTileState();
}

class _AuthenticatedMediaTileState
    extends ConsumerState<AuthenticatedMediaTile> {
  Future<({MediaResource resource, Uint8List? bytes})>? _media;

  @override
  void didUpdateWidget(covariant AuthenticatedMediaTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaId != widget.mediaId) _media = null;
  }

  Future<({MediaResource resource, Uint8List? bytes})> _load() async {
    final client = ref.read(mediaClientProvider);
    final id = widget.mediaId;
    final resource = await client.metadata(id);
    final bytes = resource.isImage ? await client.download(id) : null;
    return (resource: resource, bytes: bytes);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _media ??= _load(),
    builder: (context, snapshot) {
      final l10n = context.l10n;
      if (snapshot.connectionState != ConnectionState.done) {
        return const SizedBox(
          height: 64,
          child: Center(
            child: shadcn.CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      }
      if (snapshot.hasError) {
        return shadcn.GhostButton(
          leading: const AppIcon(Icons.refresh, size: AppIconSize.md),
          child: Text(l10n.retryAttachment),
          onPressed: () => setState(() => _media = null),
        );
      }
      final (resource: resource, bytes: bytes) = snapshot.data!;
      final client = ref.watch(mediaClientProvider);
      final title =
          resource.originalName ??
          widget.label ??
          localizedMessageType(l10n, resource.kind);

      if (resource.isAudio) {
        return AudioAttachmentCard(
          resource: resource,
          client: client,
          compact: widget.compact,
        );
      }

      void open() => openMediaViewer(
        context,
        client: client,
        mediaId: resource.id,
        title: title,
        resource: resource,
        imageBytes: bytes,
      );

      if (bytes != null) {
        final image = Image.memory(
          bytes,
          fit: widget.compact ? BoxFit.contain : BoxFit.cover,
          errorBuilder: (_, _, _) => const AppIcon(Icons.broken_image_outlined),
        );
        return Semantics(
          label: widget.label ?? resource.originalName ?? l10n.imageAttachment,
          child: shadcn.Button(
            style: const shadcn.ButtonStyle.ghost().withPadding(
              padding: EdgeInsets.zero,
            ),
            onPressed: open,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.control),
              child: SizedBox(
                height: widget.compact ? 92 : 180,
                width: double.infinity,
                child: image,
              ),
            ),
          ),
        );
      }
      return Row(
        children: [
          Expanded(
            child: AppActionRow(
              onPressed: open,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              leading: CircleAvatar(
                child: AppIcon(mediaKindIcon(resource.kind)),
              ),
              title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(formatMediaSize(l10n, resource.size)),
            ),
          ),
          MediaDownloadButton(
            key: ValueKey(resource.id),
            client: client,
            mediaId: resource.id,
            resource: resource,
          ),
        ],
      );
    },
  );
}
