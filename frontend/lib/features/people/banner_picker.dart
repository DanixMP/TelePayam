import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/features/people/banner_pixel_art.dart';
import 'package:university_messenger/features/people/profile_banner.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

enum BannerPickerAction { apply, upload, remove }

class BannerPickerResult {
  const BannerPickerResult.apply({this.preset, this.pixels})
    : action = BannerPickerAction.apply;

  const BannerPickerResult.upload()
    : action = BannerPickerAction.upload,
      preset = null,
      pixels = null;

  const BannerPickerResult.remove()
    : action = BannerPickerAction.remove,
      preset = null,
      pixels = null;

  final BannerPickerAction action;
  final BannerPreset? preset;
  final String? pixels;
}

Future<BannerPickerResult?> showBannerPicker(
  BuildContext context, {
  String? mediaId,
  BannerPreset? preset,
  String? pixels,
  String? avatarId,
}) => showDialog<BannerPickerResult>(
  context: context,
  barrierColor: Colors.black54,
  builder: (_) => _BannerPickerDialog(
    mediaId: mediaId,
    preset: preset,
    pixels: pixels,
    avatarId: avatarId,
  ),
);

enum _BannerTab { presets, pixels }

enum _BannerTool { brush, eraser, fill }

class _BannerPickerDialog extends StatefulWidget {
  const _BannerPickerDialog({
    this.mediaId,
    this.preset,
    this.pixels,
    this.avatarId,
  });

  final String? mediaId;
  final BannerPreset? preset;
  final String? pixels;
  final String? avatarId;

  @override
  State<_BannerPickerDialog> createState() => _BannerPickerDialogState();
}

class _BannerPickerDialogState extends State<_BannerPickerDialog> {
  static const _maxHistory = 60;

  late _BannerTab _tab;
  late List<int> _cells;
  late BannerPreset? _preset;
  late int _selectedColor;
  late _BannerTool _tool;

  final List<List<int>> _undoStack = [];
  final List<List<int>> _redoStack = [];
  List<int>? _strokeSnapshot;
  int? _lastPaintedIndex;
  int? _activePointer;

  bool get _hasExistingBanner =>
      widget.mediaId != null || widget.preset != null || widget.pixels != null;

  bool get _canSave => _tab == _BannerTab.pixels ? true : _preset != null;

  @override
  void initState() {
    super.initState();
    _preset = widget.preset;
    _selectedColor = 2;
    _tool = _BannerTool.brush;
    final current = BannerPixelArt.tryParse(widget.pixels);
    _tab = current != null ? _BannerTab.pixels : _BannerTab.presets;
    _cells = List.of((current ?? BannerPixelArt.starter()).cells);
  }

  void _beginStroke() {
    _strokeSnapshot = List.of(_cells);
    _lastPaintedIndex = null;
  }

  void _commitStroke() {
    final snapshot = _strokeSnapshot;
    _strokeSnapshot = null;
    _lastPaintedIndex = null;
    if (snapshot == null || listEquals(snapshot, _cells)) return;
    _pushUndo(snapshot);
  }

  void _pushUndo(List<int> snapshot) {
    _undoStack.add(snapshot);
    if (_undoStack.length > _maxHistory) _undoStack.removeAt(0);
    _redoStack.clear();
  }

  void _paintAt(Offset position, Size size) {
    if (size.isEmpty) return;
    if (position.dx < 0 ||
        position.dy < 0 ||
        position.dx >= size.width ||
        position.dy >= size.height) {
      return;
    }
    final col = math.min(
      BannerPixelArt.columns - 1,
      math.max(0, (position.dx / size.width * BannerPixelArt.columns).floor()),
    );
    final row = math.min(
      BannerPixelArt.rows - 1,
      math.max(0, (position.dy / size.height * BannerPixelArt.rows).floor()),
    );
    if (_tool == _BannerTool.fill) {
      if (_cells.every((cell) => cell == _selectedColor)) return;
      _cells = List<int>.filled(BannerPixelArt.length, _selectedColor);
      return;
    }
    final index = row * BannerPixelArt.columns + col;
    if (index == _lastPaintedIndex) return;
    _lastPaintedIndex = index;
    final color = _tool == _BannerTool.eraser ? 0 : _selectedColor;
    if (_cells[index] == color) return;
    _cells = List.of(_cells)..[index] = color;
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    setState(() {
      _redoStack.add(List.of(_cells));
      _cells = _undoStack.removeLast();
    });
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    setState(() {
      _undoStack.add(List.of(_cells));
      _cells = _redoStack.removeLast();
    });
  }

  void _clear() {
    if (_cells.every((cell) => cell == 0)) return;
    setState(() {
      _pushUndo(List.of(_cells));
      _cells = List<int>.filled(BannerPixelArt.length, 0);
    });
  }

  void _save() {
    if (_tab == _BannerTab.pixels) {
      Navigator.pop(
        context,
        BannerPickerResult.apply(pixels: BannerPixelArt.encode(_cells)),
      );
    } else if (_preset case final preset?) {
      Navigator.pop(context, BannerPickerResult.apply(preset: preset));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final screen = MediaQuery.sizeOf(context);
    final width = math.min(720.0, screen.width - 32);
    final height = math.max(340.0, math.min(660.0, screen.height - 48));
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      child: SizedBox(
        width: width,
        height: height,
        child: shadcn.Card(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 10, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        namesRoute: true,
                        child: Text(
                          l10n.profileBanner,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ),
                    AppIconButton(
                      icon: const AppIcon(shadcn.LucideIcons.x),
                      tooltip: l10n.close,
                      size: 40,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: _buildPreview(context),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: _buildTabs(context),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _tab == _BannerTab.presets
                      ? _buildPresets(context)
                      : _buildPixelEditor(context),
                ),
              ),
              _buildFooter(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreview(BuildContext context) {
    final theme = Theme.of(context);
    final showPixels = _tab == _BannerTab.pixels;
    final banner = ProfileBanner(
      mediaId: showPixels || _preset != null ? null : widget.mediaId,
      preset: showPixels ? null : _preset,
      pixels: showPixels ? BannerPixelArt.encode(_cells) : null,
    );
    return SizedBox(
      height: 144,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PositionedDirectional(
            top: 0,
            start: 0,
            end: 0,
            height: 116,
            child: banner,
          ),
          PositionedDirectional(
            start: 16,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: ContactAvatar(
                  id: widget.avatarId,
                  radius: 26,
                  fallback: const CircleAvatar(
                    radius: 26,
                    child: Icon(Icons.person_outline, size: AppIconSize.xl),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        children: [
          Expanded(
            child: _PickerTabButton(
              icon: Icons.grid_view_rounded,
              label: l10n.bannerPresets,
              selected: _tab == _BannerTab.presets,
              onPressed: () => setState(() => _tab = _BannerTab.presets),
            ),
          ),
          Expanded(
            child: _PickerTabButton(
              icon: Icons.brush_outlined,
              label: l10n.bannerPixelArt,
              selected: _tab == _BannerTab.pixels,
              onPressed: () => setState(() => _tab = _BannerTab.pixels),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresets(BuildContext context) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 3 : 2;
        return GridView.builder(
          padding: const EdgeInsets.only(bottom: 8),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 2.45,
          ),
          itemCount: BannerPreset.values.length,
          itemBuilder: (context, index) {
            final option = BannerPreset.values[index];
            return _PresetTile(
              preset: option,
              label: option.label(l10n),
              selected: _preset == option,
              onPressed: () => setState(() => _preset = option),
            );
          },
        );
      },
    );
  }

  Widget _buildPixelEditor(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        Text(
          l10n.bannerPixelHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _ToolButton(
              icon: Icons.brush_outlined,
              tooltip: l10n.bannerToolBrush,
              selected: _tool == _BannerTool.brush,
              onPressed: () => setState(() => _tool = _BannerTool.brush),
            ),
            _ToolButton(
              icon: Icons.auto_fix_normal_outlined,
              tooltip: l10n.bannerToolEraser,
              selected: _tool == _BannerTool.eraser,
              onPressed: () => setState(() => _tool = _BannerTool.eraser),
            ),
            _ToolButton(
              icon: Icons.format_color_fill,
              tooltip: l10n.bannerToolFill,
              selected: _tool == _BannerTool.fill,
              onPressed: () => setState(() => _tool = _BannerTool.fill),
            ),
            const SizedBox(width: 4),
            _ToolButton(
              icon: Icons.undo_rounded,
              tooltip: l10n.undo,
              onPressed: _undoStack.isEmpty ? null : _undo,
            ),
            _ToolButton(
              icon: Icons.redo_rounded,
              tooltip: l10n.bannerRedo,
              onPressed: _redoStack.isEmpty ? null : _redo,
            ),
            _ToolButton(
              icon: Icons.delete_sweep_outlined,
              tooltip: l10n.bannerClearCanvas,
              onPressed: _cells.every((cell) => cell == 0) ? null : _clear,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.control),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.control - 1),
                child: AspectRatio(
                  aspectRatio: BannerPixelArt.columns / BannerPixelArt.rows,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = constraints.biggest;
                      // Raw pointer events avoid competing with the
                      // surrounding scroll view, so vertical strokes paint.
                      return Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (event) {
                          if (_activePointer != null) return;
                          _activePointer = event.pointer;
                          _beginStroke();
                          setState(() => _paintAt(event.localPosition, size));
                        },
                        onPointerMove: (event) {
                          if (event.pointer != _activePointer ||
                              _tool == _BannerTool.fill) {
                            return;
                          }
                          setState(() => _paintAt(event.localPosition, size));
                        },
                        onPointerUp: (event) {
                          if (event.pointer != _activePointer) return;
                          _activePointer = null;
                          setState(_commitStroke);
                        },
                        onPointerCancel: (event) {
                          if (event.pointer != _activePointer) return;
                          _activePointer = null;
                          setState(_commitStroke);
                        },
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: BannerPixelArtPainter(
                            _cells,
                            showGrid: true,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(l10n.bannerColorPalette, style: theme.textTheme.titleSmall),
        const SizedBox(height: 6),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (var index = 0; index < BannerPixelArt.palette.length; index++)
              _PaletteSwatch(
                index: index,
                selected: _selectedColor == index,
                onPressed: () => setState(() {
                  _selectedColor = index;
                  if (_tool == _BannerTool.eraser) _tool = _BannerTool.brush;
                }),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              shadcn.OutlineButton(
                leading: const Icon(
                  Icons.upload_outlined,
                  size: AppIconSize.md,
                ),
                onPressed: () =>
                    Navigator.pop(context, const BannerPickerResult.upload()),
                child: Text(l10n.uploadProfileBanner),
              ),
              if (_hasExistingBanner)
                shadcn.GhostButton(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    size: AppIconSize.md,
                    color: theme.colorScheme.error,
                  ),
                  onPressed: () =>
                      Navigator.pop(context, const BannerPickerResult.remove()),
                  child: Text(l10n.removeProfileBanner),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              shadcn.GhostButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.cancel),
              ),
              shadcn.PrimaryButton(
                onPressed: _canSave ? _save : null,
                child: Text(l10n.bannerSave),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PickerTabButton extends StatelessWidget {
  const _PickerTabButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: shadcn.Button(
      style: selected
          ? const shadcn.ButtonStyle.secondary()
          : const shadcn.ButtonStyle.ghost(),
      onPressed: onPressed,
      disableTransition: MediaQuery.disableAnimationsOf(context),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          Icon(icon, size: AppIconSize.sm),
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    ),
  );
}

class _PresetTile extends StatelessWidget {
  const _PresetTile({
    required this.preset,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final BannerPreset preset;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.control),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(
                color: selected ? colors.primary : colors.outlineVariant,
                width: selected ? 2.5 : 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.control - 3),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProfileBanner(preset: preset),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0x99000000)],
                        stops: [0.4, 1],
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: 10,
                    end: selected ? 34 : 10,
                    bottom: 7,
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: AppTextSize.small,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (selected)
                    PositionedDirectional(
                      top: 7,
                      end: 7,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Icon(
                            Icons.check_rounded,
                            size: AppIconSize.xs,
                            color: colors.onPrimary,
                          ),
                        ),
                      ),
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

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.tooltip,
    this.selected = false,
    this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: SizedBox.square(
      dimension: 40,
      child: Semantics(
        button: true,
        selected: selected,
        label: tooltip,
        child: shadcn.Button(
          style: selected
              ? const shadcn.ButtonStyle.secondary(
                  shape: shadcn.ButtonShape.circle,
                  density: shadcn.ButtonDensity.icon,
                )
              : const shadcn.ButtonStyle.ghost(
                  shape: shadcn.ButtonShape.circle,
                  density: shadcn.ButtonDensity.icon,
                ),
          onPressed: onPressed,
          disableTransition: MediaQuery.disableAnimationsOf(context),
          child: Icon(icon, size: AppIconSize.md),
        ),
      ),
    ),
  );
}

class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch({
    required this.index,
    required this.selected,
    required this.onPressed,
  });

  final int index;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = BannerPixelArt.palette[index];
    final argb = color.toARGB32();
    final hex =
        '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    final checkColor = color.computeLuminance() > 0.55
        ? Colors.black87
        : Colors.white;
    return Tooltip(
      message: hex,
      child: Semantics(
        button: true,
        selected: selected,
        label: hex,
        child: SizedBox.square(
          dimension: 38,
          child: shadcn.Button(
            style: const shadcn.ButtonStyle.ghost(
              shape: shadcn.ButtonShape.circle,
              density: shadcn.ButtonDensity.icon,
            ),
            onPressed: onPressed,
            disableTransition: MediaQuery.disableAnimationsOf(context),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? colors.primary : colors.outlineVariant,
                  width: selected ? 3 : 1,
                ),
              ),
              child: selected
                  ? Icon(Icons.check_rounded, size: 14, color: checkColor)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
