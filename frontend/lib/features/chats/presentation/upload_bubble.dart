import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/media/cover_art.dart';
import 'package:university_messenger/core/media/media_viewer.dart';
import 'package:university_messenger/core/media/message_attachments.dart';
import 'package:university_messenger/core/media/voice_message.dart';
import 'package:university_messenger/features/chats/data/upload_queue.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

/// The attachments of a message that is still being sent. They look like the
/// sent ones, with a progress ring where the play or file button will be.
class UploadAttachments extends StatelessWidget {
  const UploadAttachments({
    required this.job,
    required this.onCancel,
    required this.onRetry,
    super.key,
  });

  final UploadJob job;
  final VoidCallback onCancel;
  final VoidCallback onRetry;

  static bool _isVisual(UploadItem item) =>
      item.kind == 'image' || item.kind == 'video';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final ink =
        DefaultTextStyle.of(context).style.color ?? theme.colorScheme.onSurface;
    final visual = job.items.where(_isVisual).toList();
    final others = job.items.where((item) => !_isVisual(item)).toList();
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (visual.isNotEmpty)
          _Mosaic(job: job, items: visual, parent: this),
        for (final (index, item) in others.indexed) ...[
          if (index > 0 || visual.isNotEmpty)
            Divider(
              height: 9,
              thickness: 0.5,
              color: ink.withValues(alpha: 0.18),
            ),
          _FileRow(
            key: ObjectKey(item),
            job: job,
            item: item,
            parent: this,
          ),
        ],
        if (job.phase == UploadPhase.failed)
          Row(
            children: [
              Expanded(
                child: Text(
                  localizedMediaError(l10n, job.error!, l10n.chatUploadFailed),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
              TextButton(
                onPressed: onCancel,
                child: Text(fa ? 'لغو' : 'Cancel'),
              ),
            ],
          ),
      ],
    );
  }
}

/// Round button of an upload: the ring fills as bytes are sent, the cross
/// cancels, and after a failure it retries.
class _ProgressButton extends StatefulWidget {
  const _ProgressButton({
    required this.job,
    required this.item,
    required this.parent,
    required this.color,
    required this.foreground,
    this.cover,
  });

  final UploadJob job;
  final UploadItem item;
  final UploadAttachments parent;
  final Color color;
  final Color foreground;
  final ImageProvider? cover;

  @override
  State<_ProgressButton> createState() => _ProgressButtonState();
}

class _ProgressButtonState extends State<_ProgressButton>
    with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_spin.repeat());
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phase = widget.job.phase;
    final failed = phase == UploadPhase.failed;
    final sending = phase == UploadPhase.sending;
    final progress = widget.item.progress;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final foreground = widget.cover == null ? widget.foreground : Colors.white;
    return Semantics(
      button: !sending,
      label: failed
          ? context.l10n.retry
          : '${fa ? 'لغو آپلود' : 'Cancel upload'} '
                '${(progress * 100).floor()}%',
      child: Material(
        color: widget.color,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: sending
              ? null
              : failed
              ? widget.parent.onRetry
              : widget.parent.onCancel,
          child: Ink(
            width: 46,
            height: 46,
            decoration: widget.cover == null
                ? null
                : BoxDecoration(
                    image: DecorationImage(
                      image: widget.cover!,
                      fit: BoxFit.cover,
                      onError: (_, _) {},
                      colorFilter: const ColorFilter.mode(
                        Colors.black38,
                        BlendMode.darken,
                      ),
                    ),
                  ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (!failed)
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: RotationTransition(
                        turns: _spin,
                        child: TweenAnimationBuilder<double>(
                          // Glides between the steps the network reports.
                          tween: Tween(end: math.max(progress, 0.04)),
                          duration: const Duration(milliseconds: 200),
                          builder: (context, value, _) =>
                              CircularProgressIndicator(
                                value: sending ? null : value,
                                strokeWidth: 2.5,
                                strokeCap: StrokeCap.round,
                                color: foreground,
                              ),
                        ),
                      ),
                    ),
                  ),
                if (!sending)
                  Icon(
                    failed ? Icons.refresh_rounded : Icons.close_rounded,
                    color: foreground,
                    size: 24,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A music file, voice note or document on its way, laid out like its card.
class _FileRow extends StatefulWidget {
  const _FileRow({
    required this.job,
    required this.item,
    required this.parent,
    super.key,
  });

  final UploadJob job;
  final UploadItem item;
  final UploadAttachments parent;

  @override
  State<_FileRow> createState() => _FileRowState();
}

class _FileRowState extends State<_FileRow> {
  ImageProvider? _cover;

  @override
  void initState() {
    super.initState();
    if (widget.item.kind == 'audio') unawaited(_loadCover());
  }

  Future<void> _loadCover() async {
    try {
      final data = await widget.item.data;
      final art = data == null ? null : extractCoverArt(data);
      if (mounted && art != null) setState(() => _cover = MemoryImage(art));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final item = widget.item;
    final ink =
        DefaultTextStyle.of(context).style.color ?? theme.colorScheme.onSurface;
    final onInk = ink.computeLuminance() > 0.5
        ? theme.colorScheme.primary
        : Colors.white;
    final small = theme.textTheme.bodySmall?.copyWith(
      color: ink.withValues(alpha: 0.7),
    );
    // Keeps a Persian size label intact inside the left-to-right row.
    String size(int bytes) => '\u2068${formatMediaSize(l10n, bytes)}\u2069';
    final sizeLabel = item.size <= 0
        ? ''
        : widget.job.phase == UploadPhase.uploading && item.progress < 1
        ? '${size((item.size * item.progress).round())} / ${size(item.size)}'
        : size(item.size);
    final voice = item.kind == 'voice';
    final seconds = (item.duration ?? 0).round();
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (voice) ...[
          CustomPaint(
            size: const Size(double.infinity, 24),
            painter: WaveformPainter(
              values: [for (final bar in item.waveform) bar / 31],
              progress: 0,
              color: ink.withValues(alpha: 0.3),
              playedColor: ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}'
            '${sizeLabel.isEmpty ? '' : ' · $sizeLabel'}',
            style: small,
          ),
        ] else ...[
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              color: ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(sizeLabel, style: small),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      // The button comes first in every language, as on the sent card.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ProgressButton(
              job: widget.job,
              item: item,
              parent: widget.parent,
              color: ink,
              foreground: onInk,
              cover: _cover,
            ),
            const SizedBox(width: 10),
            // A voice note keeps the width it will have once sent.
            if (voice)
              Flexible(
                child: SizedBox(
                  width: 110 + 100 * (seconds / 30).clamp(0.0, 1.0),
                  child: details,
                ),
              )
            else
              Expanded(child: details),
          ],
        ),
      ),
    );
  }
}

/// Photos and videos in the same mosaic as a sent album.
class _Mosaic extends StatefulWidget {
  const _Mosaic({
    required this.job,
    required this.items,
    required this.parent,
  });

  final UploadJob job;
  final List<UploadItem> items;
  final UploadAttachments parent;

  @override
  State<_Mosaic> createState() => _MosaicState();
}

class _MosaicState extends State<_Mosaic> {
  final _images = <UploadItem, ({ImageProvider image, double ratio})>{};

  @override
  void initState() {
    super.initState();
    for (final item in widget.items) {
      if (item.kind == 'image') unawaited(_load(item));
    }
  }

  Future<void> _load(UploadItem item) async {
    try {
      final data = await item.data;
      if (data == null) return;
      final decoded = await decodeImageFromList(data);
      final ratio = decoded.width / decoded.height;
      decoded.dispose();
      if (mounted) {
        setState(
          () => _images[item] = (image: MemoryImage(data), ratio: ratio),
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = math.min(constraints.maxWidth, 420.0);
      final items = widget.items;
      final rects = mosaicLayout([
        for (final item in items) _images[item]?.ratio ?? 1,
      ], width);
      return Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.control),
          child: SizedBox(
            width: width,
            height: rects.map((rect) => rect.bottom).reduce(math.max),
            child: Stack(
              children: [
                for (var i = 0; i < items.length; i++)
                  Positioned.fromRect(
                    rect: rects[i],
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_images[items[i]] case final loaded?)
                          Image(
                            image: loaded.image,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          )
                        else
                          const ColoredBox(color: Colors.black87),
                        Center(
                          child: _ProgressButton(
                            job: widget.job,
                            item: items[i],
                            parent: widget.parent,
                            color: Colors.black54,
                            foreground: Colors.white,
                          ),
                        ),
                      ],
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
