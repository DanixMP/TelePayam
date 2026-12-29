import 'package:university_messenger/app/theme/app_metrics.dart';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Longest side of a cropped photo, which keeps the PNG under the upload limit.
const _maxCropSide = 2048.0;
const _wholeImage = Rect.fromLTWH(0, 0, 1, 1);

String _extension(XFile file) => file.name.split('.').last.toLowerCase();

bool isPhotoFile(XFile file) =>
    const {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(_extension(file));

bool isVisualFile(XFile file) =>
    isPhotoFile(file) || const {'mp4', 'webm'}.contains(_extension(file));

String _text(BuildContext context, String fa, String en) =>
    Localizations.localeOf(context).languageCode == 'fa' ? fa : en;

/// What the preview was closed with. With [send] false the person went back and
/// [files] is what stays staged.
typedef AttachmentPreviewResult = ({
  List<XFile> files,
  String caption,
  bool send,
});

Future<AttachmentPreviewResult?> openAttachmentPreview(
  BuildContext context, {
  required List<XFile> files,
  required String caption,
}) => Navigator.of(context, rootNavigator: true).push<AttachmentPreviewResult>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => _PreviewPage(files: files, caption: caption),
  ),
);

class _Entry {
  _Entry(this.original) : file = original;

  /// Cropping always starts again from the picked file.
  final XFile original;
  XFile file;
  Rect crop = _wholeImage;
  bool selected = true;
  Future<Uint8List>? _bytes;

  Future<Uint8List> get bytes => _bytes ??= file.readAsBytes();

  void replace(XFile next, Rect area) {
    file = next;
    crop = area;
    _bytes = null;
  }
}

class _PreviewPage extends StatefulWidget {
  const _PreviewPage({required this.files, required this.caption});

  final List<XFile> files;
  final String caption;

  @override
  State<_PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends State<_PreviewPage> {
  late final _entries = [for (final file in widget.files) _Entry(file)];
  late final _caption = TextEditingController(text: widget.caption);
  final _pages = PageController();
  var _index = 0;

  @override
  void dispose() {
    _caption.dispose();
    _pages.dispose();
    super.dispose();
  }

  List<XFile> get _selected => [
    for (final entry in _entries)
      if (entry.selected) entry.file,
  ];

  void _close({required bool send}) => Navigator.pop(context, (
    files: _selected,
    caption: _caption.text,
    send: send,
  ));

  Future<void> _crop(_Entry entry) async {
    final result = await Navigator.of(context).push<(XFile, Rect)>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _CropPage(file: entry.original, initial: entry.crop),
      ),
    );
    if (result == null || !mounted) return;
    setState(() => entry.replace(result.$1, result.$2));
  }

  Widget _page(_Entry entry) {
    if (!isPhotoFile(entry.file)) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isVisualFile(entry.file)
                ? Icons.movie_outlined
                : Icons.insert_drive_file_outlined,
            size: 72,
          ),
          const SizedBox(height: 12),
          Text(entry.file.name, textAlign: TextAlign.center),
        ],
      );
    }
    return FutureBuilder<Uint8List>(
      future: entry.bytes,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (snapshot.hasError) {
          return const Center(child: Icon(Icons.broken_image_outlined));
        }
        if (bytes == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return Image.memory(
          bytes,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) =>
              const Center(child: Icon(Icons.broken_image_outlined)),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = _entries[_index];
    final count = _selected.length;
    final primary = Theme.of(context).colorScheme.primary;
    // GIFs would lose their animation, so only still photos can be cropped.
    final canCrop = isPhotoFile(entry.file) && _extension(entry.file) != 'gif';
    final number = _entries
        .take(_index + 1)
        .where((item) => item.selected)
        .length;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close(send: false);
      },
      child: Theme(
        data: ThemeData(
          brightness: Brightness.dark,
          colorSchemeSeed: primary,
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
        ),
        child: Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            leading: BackButton(onPressed: () => _close(send: false)),
            title: _entries.length > 1
                ? Text(
                    '${_index + 1} / ${_entries.length}',
                    textDirection: TextDirection.ltr,
                  )
                : null,
            actions: [
              IconButton(
                tooltip: _text(context, 'انتخاب', 'Select'),
                isSelected: entry.selected,
                onPressed: () =>
                    setState(() => entry.selected = !entry.selected),
                icon: CircleAvatar(
                  radius: 14,
                  backgroundColor: entry.selected ? primary : Colors.white24,
                  child: Text(
                    entry.selected ? '$number' : '',
                    style: const TextStyle(color: Colors.white, fontSize: AppTextSize.small),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: ScrollConfiguration(
                    // Lets desktop and web users swipe with the mouse too.
                    behavior: ScrollConfiguration.of(
                      context,
                    ).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: _entries.length,
                      onPageChanged: (index) => setState(() => _index = index),
                      itemBuilder: (_, index) => Opacity(
                        opacity: _entries[index].selected ? 1 : .4,
                        child: _page(_entries[index]),
                      ),
                    ),
                  ),
                ),
                if (canCrop)
                  IconButton(
                    tooltip: _text(context, 'برش', 'Crop'),
                    onPressed: () => _crop(entry),
                    icon: const Icon(Icons.crop_rounded),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('preview-caption'),
                          controller: _caption,
                          minLines: 1,
                          maxLines: 4,
                          maxLength: 20000,
                          decoration: InputDecoration(
                            hintText: _text(
                              context,
                              'افزودن کپشن…',
                              'Add a caption…',
                            ),
                            counterText: '',
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Badge(
                        isLabelVisible: _entries.length > 1,
                        label: Text('$count'),
                        child: IconButton.filled(
                          key: const ValueKey('preview-send'),
                          tooltip: _text(context, 'ارسال', 'Send'),
                          onPressed: count == 0
                              ? null
                              : () => _close(send: true),
                          icon: const Icon(Icons.send_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CropPage extends StatefulWidget {
  const _CropPage({required this.file, required this.initial});

  final XFile file;
  final Rect initial;

  @override
  State<_CropPage> createState() => _CropPageState();
}

class _CropPageState extends State<_CropPage> {
  ui.Image? _image;
  late Rect _crop = widget.initial;

  /// Which edges follow the finger; all of them means moving the frame.
  var _edges = (left: false, top: false, right: false, bottom: false);
  var _saving = false;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final image = await decodeImageFromList(await widget.file.readAsBytes());
      if (!mounted) return image.dispose();
      setState(() => _image = image);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  void _start(Offset point, Rect frame) {
    const reach = 36.0;
    final left = (point.dx - frame.left).abs() < reach;
    final right = !left && (point.dx - frame.right).abs() < reach;
    final top = (point.dy - frame.top).abs() < reach;
    final bottom = !top && (point.dy - frame.bottom).abs() < reach;
    final move = !(left || right || top || bottom) && frame.contains(point);
    _edges = (
      left: left || move,
      top: top || move,
      right: right || move,
      bottom: bottom || move,
    );
  }

  void _drag(Offset delta, Size size) {
    const min = 0.1;
    var dx = delta.dx / size.width;
    var dy = delta.dy / size.height;
    var Rect(:left, :top, :right, :bottom) = _crop;
    if (_edges.left && _edges.right) {
      dx = dx.clamp(-left, 1 - right);
      left += dx;
      right += dx;
    } else if (_edges.left) {
      left = (left + dx).clamp(0, right - min);
    } else if (_edges.right) {
      right = (right + dx).clamp(left + min, 1);
    }
    if (_edges.top && _edges.bottom) {
      dy = dy.clamp(-top, 1 - bottom);
      top += dy;
      bottom += dy;
    } else if (_edges.top) {
      top = (top + dy).clamp(0, bottom - min);
    } else if (_edges.bottom) {
      bottom = (bottom + dy).clamp(top + min, 1);
    }
    setState(() => _crop = Rect.fromLTRB(left, top, right, bottom));
  }

  Future<void> _done() async {
    final image = _image;
    if (image == null || _saving) return;
    if (_crop == _wholeImage) {
      Navigator.pop(context, (widget.file, _crop));
      return;
    }
    setState(() => _saving = true);
    try {
      final source = Rect.fromLTRB(
        _crop.left * image.width,
        _crop.top * image.height,
        _crop.right * image.width,
        _crop.bottom * image.height,
      );
      final scale = math.min(1.0, _maxCropSide / source.longestSide);
      final width = math.max(1, (source.width * scale).round());
      final height = math.max(1, (source.height * scale).round());
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawImageRect(
        image,
        source,
        Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        Paint()..filterQuality = FilterQuality.high,
      );
      final picture = recorder.endRecording();
      final output = await picture.toImage(width, height);
      final data = await output.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      output.dispose();
      final bytes = data!.buffer.asUint8List();
      final dot = widget.file.name.lastIndexOf('.');
      final name = '${widget.file.name.substring(0, dot)}-crop.png';
      if (!mounted) return;
      Navigator.pop(context, (
        // Outside the web the name comes from the path, and the length must
        // be given for a file that only exists in memory.
        XFile.fromData(
          bytes,
          name: name,
          path: name,
          length: bytes.length,
          mimeType: 'image/png',
        ),
        _crop,
      ));
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return Theme(
      data: ThemeData(
        brightness: Brightness.dark,
        fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          actions: [
            IconButton(
              tooltip: _text(context, 'بازنشانی', 'Reset'),
              onPressed: () => setState(() => _crop = _wholeImage),
              icon: const Icon(Icons.restart_alt_rounded),
            ),
            IconButton(
              tooltip: _text(context, 'تأیید', 'Done'),
              onPressed: image == null || _saving ? null : _done,
              icon: const Icon(Icons.check_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _failed
                ? const Center(child: Icon(Icons.broken_image_outlined))
                : image == null || _saving
                ? const Center(child: CircularProgressIndicator())
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final scale = math.min(
                        constraints.maxWidth / image.width,
                        constraints.maxHeight / image.height,
                      );
                      final size = Size(
                        image.width * scale,
                        image.height * scale,
                      );
                      final frame = Rect.fromLTRB(
                        _crop.left * size.width,
                        _crop.top * size.height,
                        _crop.right * size.width,
                        _crop.bottom * size.height,
                      );
                      return Center(
                        child: GestureDetector(
                          dragStartBehavior: DragStartBehavior.down,
                          onPanStart: (d) => _start(d.localPosition, frame),
                          onPanUpdate: (d) => _drag(d.delta, size),
                          child: CustomPaint(
                            size: size,
                            foregroundPainter: _CropPainter(frame),
                            child: SizedBox.fromSize(
                              size: size,
                              child: RawImage(image: image, fit: BoxFit.fill),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

class _CropPainter extends CustomPainter {
  const _CropPainter(this.frame);

  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRect(frame),
      Paint()..color = Colors.black54,
    );
    final line = Paint()
      ..color = Colors.white70
      ..style = PaintingStyle.stroke;
    canvas.drawRect(frame, line);
    for (var i = 1; i < 3; i++) {
      final x = frame.left + frame.width * i / 3;
      final y = frame.top + frame.height * i / 3;
      canvas.drawLine(Offset(x, frame.top), Offset(x, frame.bottom), line);
      canvas.drawLine(Offset(frame.left, y), Offset(frame.right, y), line);
    }
    final handle = Paint()..color = Colors.white;
    for (final corner in [
      frame.topLeft,
      frame.topRight,
      frame.bottomLeft,
      frame.bottomRight,
    ]) {
      canvas.drawCircle(corner, 7, handle);
    }
  }

  @override
  bool shouldRepaint(_CropPainter oldDelegate) => oldDelegate.frame != frame;
}
