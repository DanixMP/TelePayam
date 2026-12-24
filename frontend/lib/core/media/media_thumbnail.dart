import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/media_viewer.dart';
import 'package:university_messenger/core/storage/media_cache.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

typedef MediaBytesRequest = ({String id, String? category});

final mediaBytesProvider =
    FutureProvider.autoDispose.family<Uint8List, MediaBytesRequest>((ref, key) {
      ref.watch(
        authControllerProvider.select((auth) => auth.state.account?.id),
      );
      return ref
          .watch(mediaClientProvider)
          .download(key.id, category: key.category);
    });

class MediaThumbnail extends ConsumerWidget {
  const MediaThumbnail(
    this.id, {
    this.fit = BoxFit.cover,
    this.label,
    this.openInViewer = false,
    this.cacheCategory,
    this.decodeErrorIcon = Icons.broken_image_outlined,
    super.key,
  });
  final String id;
  final BoxFit fit;
  final String? label;
  final bool openInViewer;
  final String? cacheCategory;
  final IconData decodeErrorIcon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final request = (id: id, category: cacheCategory);
    return ref
      .watch(mediaBytesProvider(request))
      .when(
        data: (bytes) {
          final image = Image.memory(
            bytes,
            fit: fit,
            semanticLabel: label,
            errorBuilder: (_, _, _) => AppIcon(decodeErrorIcon),
          );
          if (!openInViewer) return image;
          final l10n = context.l10n;
          return Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(child: image),
              Tooltip(
                message: l10n.viewProfilePhoto,
                child: shadcn.Button(
                  style:
                      const shadcn.ButtonStyle.ghost(
                            shape: shadcn.ButtonShape.circle,
                          )
                          .withPadding(padding: EdgeInsets.zero)
                          .withBackgroundColor(hoverColor: Colors.transparent),
                  onPressed: () => openMediaViewer(
                    context,
                    client: ref.read(mediaClientProvider),
                    mediaId: id,
                    title: label ?? l10n.profilePhoto,
                    imageBytes: bytes,
                    cacheCategory: cacheCategory,
                  ),
                  child: Align(
                    alignment: const Alignment(0, 0.84),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        shape: const CircleBorder(),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(5),
                        child: AppIcon(
                          Icons.open_in_full_rounded,
                          size: AppIconSize.xs,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: SizedBox.square(
            dimension: 16,
            child: shadcn.CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        error: (_, _) => AppIconButton(
          tooltip: context.l10n.retryImage,
          icon: const AppIcon(Icons.refresh),
          onPressed: () => ref.invalidate(mediaBytesProvider(request)),
        ),
      );
  }
}

class ContactAvatar extends StatelessWidget {
  const ContactAvatar({
    required this.id,
    required this.fallback,
    this.radius = 20,
    this.openInViewer = false,
    super.key,
  });
  final String? id;
  final Widget fallback;
  final double radius;
  final bool openInViewer;
  @override
  Widget build(BuildContext context) => id == null
      ? fallback
      : ClipOval(
          child: SizedBox.square(
            dimension: radius * 2,
            child: MediaThumbnail(
              id!,
              label: context.l10n.profilePhoto,
              openInViewer: openInViewer,
              cacheCategory: MediaCacheKinds.profile,
            ),
          ),
        );
}

class PresenceAvatar extends ConsumerWidget {
  const PresenceAvatar({
    required this.userId,
    required this.id,
    required this.fallback,
    this.isOnline = false,
    this.radius = 20,
    super.key,
  });

  final String userId;
  final String? id;
  final Widget fallback;
  final bool isOnline;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liveStatus = ref.watch(
      presenceProvider.select((statuses) => statuses[userId]),
    );
    final online = liveStatus?.isOnline ?? isOnline;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ContactAvatar(id: id, fallback: fallback, radius: radius),
        if (online)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: radius * 0.42,
              height: radius * 0.42,
              decoration: BoxDecoration(
                color: const Color(0xFF22C55E),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.surface,
                  width: 2,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
