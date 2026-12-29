import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/media/authenticated_media.dart';
import 'package:university_messenger/core/media/media_client.dart';
import 'package:university_messenger/core/media/media_viewer.dart';
import 'package:university_messenger/core/media/playback_native.dart'
    if (dart.library.js_interop) 'package:university_messenger/core/media/playback_web.dart';
import 'package:university_messenger/core/media/playback_source.dart';
import 'package:video_player/video_player.dart';

const _gap = 2.0;
const _maxMosaicWidth = 420.0;

/// Telegram-like placement of photos and videos with the given width / height
/// [ratios] inside [width]. Returns one rectangle per item, in order.
List<Rect> mosaicLayout(List<double> ratios, double width) {
  final r = [for (final value in ratios) value.clamp(0.6, 2.2).toDouble()];
  final n = r.length;
  if (n == 0) return const [];
  if (n == 1) {
    final height = (width / r[0]).clamp(width * 0.5, width * 1.25);
    return [Rect.fromLTWH(0, 0, width, height)];
  }

  // A tall first item takes a column of its own, the rest stack beside it.
  if ((n == 3 || n == 4) && r[0] < 1) {
    final height = width;
    final left = width * 0.62;
    final cell = (height - _gap * (n - 2)) / (n - 1);
    return [
      Rect.fromLTWH(0, 0, left, height),
      for (var i = 0; i < n - 1; i++)
        Rect.fromLTWH(
          left + _gap,
          i * (cell + _gap),
          width - left - _gap,
          cell,
        ),
    ];
  }

  // Otherwise justified rows of up to three: pick the split whose total
  // height is closest to a comfortable bubble, without very flat rows.
  double rowHeight(int start, int count) =>
      (width - _gap * (count - 1)) /
      r.sublist(start, start + count).fold(0.0, (a, b) => a + b);
  final wide = r.every((value) => value > 1.3);
  final target = width * (n == 2 && !wide ? 0.7 : 1.15);
  var best = <int>[];
  var bestCost = double.infinity;
  void split(int start, List<int> rows, double height, double penalty) {
    if (start == n) {
      final cost = (height - _gap - target).abs() + penalty;
      if (cost < bestCost) {
        bestCost = cost;
        best = rows;
      }
      return;
    }
    for (var count = 1; count <= math.min(3, n - start); count++) {
      final h = rowHeight(start, count);
      split(
        start + count,
        [...rows, count],
        height + h + _gap,
        penalty + math.max(0, width * 0.25 - h) * 4,
      );
    }
  }

  split(0, const [], 0, 0);

  final rects = <Rect>[];
  var top = 0.0;
  var index = 0;
  for (final count in best) {
    final natural = rowHeight(index, count);
    final height = natural.clamp(width * 0.25, width * 0.9);
    var left = 0.0;
    for (var i = 0; i < count; i++) {
      // Each row always fills the whole width.
      final w = r[index + i] * natural;
      rects.add(Rect.fromLTWH(left, top, w, height));
      left += w + _gap;
    }
    index += count;
    top += height + _gap;
  }
  return rects;
}

typedef _Item = ({
  String id,
  MediaResource? resource,
  Uint8List? bytes,
  double ratio,
});

/// All attachments of one message: photos and videos form a mosaic, every
/// other file (music, documents) sits in its own card.
class MessageAttachments extends ConsumerStatefulWidget {
  const MessageAttachments({required this.ids, this.label, super.key});

  final List<String> ids;
  final String? label;

  @override
  ConsumerState<MessageAttachments> createState() => _MessageAttachmentsState();
}

class _MessageAttachmentsState extends ConsumerState<MessageAttachments> {
  late Future<List<_Item>> _items = _load();

  @override
  void didUpdateWidget(covariant MessageAttachments oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ids.join(',') != widget.ids.join(',')) _items = _load();
  }

  Future<List<_Item>> _load() =>
      Future.wait([for (final id in widget.ids) _loadItem(id)]);

  Future<_Item> _loadItem(String id) async {
    final client = ref.read(mediaClientProvider);
    MediaResource? resource;
    Uint8List? bytes;
    var ratio = 1.0;
    try {
      resource = await client.metadata(id);
      final width = resource.width ?? 0;
      final height = resource.height ?? 0;
      if (width > 0 && height > 0) ratio = width / height;
      if (resource.isImage) {
        bytes = await client.download(id);
        // Unlike ImageDescriptor, this also reports the size on the web.
        final image = await decodeImageFromList(bytes);
        ratio = image.width / image.height;
        image.dispose();
      }
    } catch (_) {
      // A failed item falls back to the single tile, which offers a retry.
      if (bytes == null) resource = null;
    }
    return (id: id, resource: resource, bytes: bytes, ratio: ratio);
  }

  static bool _isVisual(_Item item) {
    final resource = item.resource;
    if (resource == null || resource.isAudio) return false;
    return resource.isVideo || item.bytes != null;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<_Item>>(
    future: _items,
    builder: (context, snapshot) {
      final items = snapshot.data;
      if (items == null) {
        return const SizedBox(
          height: 64,
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      }
      final visual = items.where(_isVisual).toList();
      final others = items.where((item) => !_isVisual(item)).toList();
      final ink =
          DefaultTextStyle.of(context).style.color ??
          Theme.of(context).colorScheme.onSurface;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (visual.isNotEmpty) _Mosaic(items: visual),
          for (final (index, item) in others.indexed) ...[
            // A hairline is enough to tell neighbouring files apart.
            if (index > 0 || visual.isNotEmpty)
              Divider(
                height: 9,
                thickness: 0.5,
                color: ink.withValues(alpha: 0.18),
              ),
            AuthenticatedMediaTile(
              key: ValueKey(item.id),
              mediaId: item.id,
              label: widget.label,
            ),
          ],
        ],
      );
    },
  );
}

class _Mosaic extends StatefulWidget {
  const _Mosaic({required this.items});

  final List<_Item> items;

  @override
  State<_Mosaic> createState() => _MosaicState();
}

class _MosaicState extends State<_Mosaic> {
  /// Video shapes, known only once their first frame has loaded.
  final _videoRatios = <String, double>{};

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = math.min(constraints.maxWidth, _maxMosaicWidth);
      final items = widget.items;
      final rects = mosaicLayout([
        for (final item in items) _videoRatios[item.id] ?? item.ratio,
      ], width);
      return Align(
        alignment: Alignment.center,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.control),
          child: SizedBox(
            width: width,
            height: rects.map((rect) => rect.bottom).reduce(math.max),
            child: Stack(
              children: [
                for (var i = 0; i < items.length; i++)
                  Positioned.fromRect(
                    key: ValueKey(items[i].id),
                    rect: rects[i],
                    child: _Tile(
                      item: items[i],
                      onRatio: (ratio) =>
                          setState(() => _videoRatios[items[i].id] = ratio),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _Tile extends ConsumerStatefulWidget {
  const _Tile({required this.item, required this.onRatio});

  final _Item item;
  final ValueChanged<double> onRatio;

  @override
  ConsumerState<_Tile> createState() => _TileState();
}

class _TileState extends ConsumerState<_Tile> {
  PlaybackSource? _video;

  @override
  void initState() {
    super.initState();
    if (widget.item.resource!.isVideo) unawaited(_loadFrame());
  }

  /// Shows the first frame of a video. Where that is impossible (no in-app
  /// playback, broken download) the dark tile with the play button stays.
  Future<void> _loadFrame() async {
    PlaybackSource? source;
    try {
      final bytes = await ref
          .read(mediaClientProvider)
          .download(widget.item.id);
      if (!mounted) return;
      source = await preparePlayback(bytes, widget.item.resource!.mime);
      await source.player.initialize().timeout(const Duration(seconds: 12));
      if (mounted) {
        setState(() => _video = source);
        final size = source.player.value.size;
        if (size.width > 0 && size.height > 0) {
          widget.onRatio(size.width / size.height);
        }
        return;
      }
    } catch (_) {}
    if (source != null) unawaited(_release(source));
  }

  Future<void> _release(PlaybackSource source) async {
    try {
      await source.player.dispose();
      await source.release();
    } catch (_) {}
  }

  @override
  void dispose() {
    if (_video case final video?) unawaited(_release(video));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resource = widget.item.resource!;
    final bytes = widget.item.bytes;
    final player = _video?.player;
    final length = player?.value.duration;
    return Semantics(
      button: true,
      label: resource.originalName,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openMediaViewer(
          context,
          client: ref.read(mediaClientProvider),
          mediaId: resource.id,
          title: resource.originalName ?? '',
          resource: resource,
          imageBytes: bytes,
          heroTag: this,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (bytes != null)
              Hero(
                tag: this,
                child: Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              )
            else
              const ColoredBox(color: Colors.black87),
            if (player != null)
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox.fromSize(
                  size: player.value.size,
                  child: IgnorePointer(child: VideoPlayer(player)),
                ),
              ),
            if (resource.isVideo)
              const Center(
                child: CircleAvatar(
                  backgroundColor: Colors.black54,
                  child: Icon(Icons.play_arrow_rounded, color: Colors.white),
                ),
              ),
            if (length != null && length > Duration.zero)
              Positioned(
                left: 6,
                top: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      '${length.inMinutes}:'
                      '${(length.inSeconds % 60).toString().padLeft(2, '0')}',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(color: Colors.white, fontSize: AppTextSize.caption),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
