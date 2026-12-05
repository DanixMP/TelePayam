import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/media_client.dart';
import 'package:university_messenger/core/network/api_client.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';

/// The galleries a conversation can show, in the order a profile lists them.
/// [id] is the `kind` value the server expects.
enum SharedMediaKind {
  photos(Icons.image_outlined),
  videos(Icons.videocam_outlined),
  files(Icons.insert_drive_file_outlined),
  audio(Icons.headphones_outlined),
  links(Icons.link_rounded),
  gifs(Icons.gif_box_outlined);

  const SharedMediaKind(this.icon);

  final IconData icon;

  String get id => name;

  /// Photos, videos and GIFs are browsed as a grid, the rest as a list.
  bool get isGrid => this == photos || this == videos || this == gifs;

  static SharedMediaKind? fromId(String? id) =>
      values.where((kind) => kind.name == id).firstOrNull;

  String tabLabel(AppLocalizations l10n) => switch (this) {
    photos => l10n.sharedTabPhotos,
    videos => l10n.sharedTabVideos,
    files => l10n.sharedTabFiles,
    audio => l10n.sharedTabMusic,
    links => l10n.sharedTabLinks,
    gifs => l10n.sharedTabGifs,
  };

  String countLabel(AppLocalizations l10n, int count) => switch (this) {
    photos => l10n.sharedPhotosCount(count),
    videos => l10n.sharedVideosCount(count),
    files => l10n.sharedFilesCount(count),
    audio => l10n.sharedAudioCount(count),
    links => l10n.sharedLinksCount(count),
    gifs => l10n.sharedGifsCount(count),
  };
}

class SharedMediaSummary {
  const SharedMediaSummary(this.counts);

  factory SharedMediaSummary.fromJson(Map<String, dynamic> json) =>
      SharedMediaSummary({
        for (final kind in SharedMediaKind.values)
          kind: (json[kind.id] as num?)?.toInt() ?? 0,
      });

  final Map<SharedMediaKind, int> counts;

  int countOf(SharedMediaKind kind) => counts[kind] ?? 0;

  /// Kinds that have at least one item, in display order.
  List<SharedMediaKind> get available => [
    for (final kind in SharedMediaKind.values)
      if (countOf(kind) > 0) kind,
  ];
}

class SharedMediaItem {
  const SharedMediaItem({
    required this.messageId,
    required this.sequence,
    required this.createdAt,
    this.media,
    this.url,
    this.text,
  });

  factory SharedMediaItem.fromJson(Map<String, dynamic> json) =>
      SharedMediaItem(
        messageId: json['message_id'].toString(),
        sequence: (json['seq'] as num?)?.toInt() ?? 0,
        createdAt: _serverTime(json['created_at']) ?? DateTime.now(),
        media: json['media'] is Map
            ? MediaResource.fromJson(
                Map<String, dynamic>.from(json['media'] as Map),
              )
            : null,
        url: json['url'] as String?,
        text: json['text'] as String?,
      );

  final String messageId;
  final int sequence;
  final DateTime createdAt;

  /// Set for photos, videos, GIFs, files and music.
  final MediaResource? media;

  /// Set for links, together with the [text] of the message it came from.
  final String? url;
  final String? text;

  /// One message can carry several attachments or links, so the message id
  /// alone does not identify a row.
  String get key => '$messageId:${media?.id ?? url}';
}

class SharedMediaPage {
  const SharedMediaPage({required this.items, this.nextCursor});

  final List<SharedMediaItem> items;
  final String? nextCursor;
}

Future<SharedMediaPage> fetchSharedMedia(
  ApiClient api,
  String conversationId,
  SharedMediaKind kind, {
  String? before,
  int limit = 60,
}) async {
  final response = await api.dio.get<Map<String, dynamic>>(
    '/conversations/$conversationId/shared-media',
    queryParameters: {'kind': kind.id, 'limit': limit, 'before': ?before},
  );
  final data = response.data!;
  return SharedMediaPage(
    items: (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map(
          (item) => SharedMediaItem.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false),
    nextCursor: data['next_cursor'] as String?,
  );
}

final sharedMediaSummaryProvider = FutureProvider.autoDispose
    .family<SharedMediaSummary, String>((ref, conversationId) async {
      ref.watch(
        authControllerProvider.select((auth) => auth.state.account?.id),
      );
      final response = await ref
          .watch(apiClientProvider)
          .get('/conversations/$conversationId/shared-media/summary');
      return SharedMediaSummary.fromJson(response.data!);
    });

DateTime? _serverTime(Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  return DateTime.tryParse(
    RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(raw) ? raw : '${raw}Z',
  )?.toLocal();
}
