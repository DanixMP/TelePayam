import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

/// Telegram-style selection: long press an item, then slide up or down to
/// cover its neighbours. Sliding back undoes what the slide added.
///
/// Wraps the scrolling list itself, so the gesture survives rows being
/// recycled while the list auto-scrolls near its edges.
class DragSelect extends StatefulWidget {
  const DragSelect({
    required this.ids,
    required this.selected,
    required this.onChanged,
    required this.child,
    super.key,
  });

  /// Every selectable item, in the order the list shows them.
  final List<String> ids;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;
  final Widget child;

  @override
  State<DragSelect> createState() => _DragSelectState();
}

/// Marks [child] as the row of the selectable item [id].
class DragSelectItem extends StatelessWidget {
  const DragSelectItem({required this.id, required this.child, super.key});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => MetaData(
    metaData: _DragTag(id, context),
    behavior: HitTestBehavior.opaque,
    child: child,
  );
}

class _DragTag {
  const _DragTag(this.id, this.context);

  final String id;
  final BuildContext context;
}

class _DragSelectState extends State<DragSelect> {
  static const _edge = 72.0;
  static const _maxStep = 14.0;

  String? _anchor;
  String? _current;
  var _base = <String>{};
  var _adding = true;
  var _pointer = Offset.zero;
  ScrollPosition? _position;
  Timer? _scrollTimer;

  /// The part of the list that is not covered by system bars.
  Rect _viewport() {
    final box = context.findRenderObject()! as RenderBox;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    final bottom =
        MediaQuery.sizeOf(context).height -
        MediaQuery.paddingOf(context).bottom;
    return Rect.fromLTRB(
      rect.left,
      rect.top,
      rect.right,
      rect.bottom < bottom ? rect.bottom : bottom,
    );
  }

  _DragTag? _itemAt(Offset global) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
      result,
      global,
      View.of(context).viewId,
    );
    for (final entry in result.path) {
      final target = entry.target;
      if (target is RenderMetaData && target.metaData is _DragTag) {
        return target.metaData as _DragTag;
      }
    }
    return null;
  }

  void _start(LongPressStartDetails details) {
    final item = _itemAt(details.globalPosition);
    if (item == null) return;
    _anchor = _current = item.id;
    _base = Set.of(widget.selected);
    _adding = !_base.contains(item.id);
    _pointer = details.globalPosition;
    _position = Scrollable.maybeOf(item.context)?.position;
    HapticFeedback.mediumImpact();
    _apply();
  }

  void _move(LongPressMoveUpdateDetails details) {
    if (_anchor == null) return;
    _pointer = details.globalPosition;
    _extend();
    _scrollTimer ??= Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _autoScroll(),
    );
  }

  void _extend() {
    final view = _viewport();
    // Sideways drift and positions past an edge still pick the nearest row.
    final item = _itemAt(
      Offset(view.center.dx, _pointer.dy.clamp(view.top + 1, view.bottom - 1)),
    );
    if (item == null || item.id == _current) return;
    _current = item.id;
    HapticFeedback.selectionClick();
    _apply();
  }

  void _apply() {
    final from = widget.ids.indexOf(_anchor!);
    final to = widget.ids.indexOf(_current!);
    if (from < 0 || to < 0) return;
    final range = widget.ids
        .sublist(from < to ? from : to, (from < to ? to : from) + 1)
        .toSet();
    widget.onChanged(_adding ? _base.union(range) : _base.difference(range));
  }

  void _autoScroll() {
    final position = _position;
    if (!mounted || position == null || !position.hasPixels) return;
    final view = _viewport();
    final above = view.top + _edge - _pointer.dy;
    final below = _pointer.dy - (view.bottom - _edge);
    final strength = above > 0 ? -above : (below > 0 ? below : 0.0);
    if (strength == 0) return;
    final next =
        (position.pixels + (strength / _edge).clamp(-1.0, 1.0) * _maxStep)
            .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (next == position.pixels) return;
    position.jumpTo(next);
    _extend();
  }

  void _stop() {
    _scrollTimer?.cancel();
    _scrollTimer = null;
    _anchor = _current = null;
    _position = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    excludeFromSemantics: true,
    onLongPressStart: _start,
    onLongPressMoveUpdate: _move,
    onLongPressEnd: (_) => _stop(),
    onLongPressCancel: _stop,
    child: widget.child,
  );
}
