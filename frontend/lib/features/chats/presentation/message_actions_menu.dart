import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:university_messenger/features/chats/presentation/message_receipts.dart';
import 'package:flutter/rendering.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

/// A sharp, pixel-exact copy of the tapped bubble.
///
/// It is captured right before the menu opens and painted above the blur, so
/// the message stays perfectly sharp next to the menu on every platform
/// (no reliance on clipping a BackdropFilter).
class MessageMenuSnapshot {
  MessageMenuSnapshot._(this.image, this.rect) : created = DateTime.now();

  final ui.Image image;
  final Rect rect; // global coordinates of the full bubble
  final DateTime created;
  static MessageMenuSnapshot? _current;

  static Future<void> capture(GlobalKey key) async {
    _current?.image.dispose();
    _current = null;
    try {
      final context = key.currentContext;
      final object = context?.findRenderObject();
      if (context == null ||
          object is! RenderRepaintBoundary ||
          !object.hasSize) {
        return;
      }
      final ratio = View.of(context).devicePixelRatio;
      final image = await object.toImage(pixelRatio: ratio);
      _current = MessageMenuSnapshot._(
        image,
        object.localToGlobal(Offset.zero) & object.size,
      );
    } catch (_) {
      _current = null;
    }
  }

  static MessageMenuSnapshot? _take(Rect anchor) {
    final snapshot = _current;
    _current = null;
    if (snapshot == null) return null;
    final fresh =
        DateTime.now().difference(snapshot.created) <
        const Duration(seconds: 3);
    if (fresh && snapshot.rect.inflate(2).contains(anchor.center)) {
      return snapshot;
    }
    snapshot.image.dispose();
    return null;
  }
}

class _SnapshotPainter extends CustomPainter {
  const _SnapshotPainter(this.image, this.rect, this.clip);

  final ui.Image image;
  final Rect rect;
  final Rect clip;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(clip);
    paintImage(
      canvas: canvas,
      rect: rect,
      image: image,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.medium,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SnapshotPainter old) =>
      old.image != image || old.rect != rect || old.clip != clip;
}

/// One row in the floating message menu.
class MessageMenuAction {
  const MessageMenuAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;
}

/// Shows a Telegram-style context menu anchored to a message bubble.
///
/// * The rest of the screen is dimmed + blurred, the tapped bubble stays sharp.
/// * A quick-reaction pill appears above the bubble.
/// * The action list appears below the bubble (or above it when there is no
///   room), aligned to the bubble's outer edge.
///
/// [anchor] is the bubble's rectangle in global coordinates.
Future<void> showMessageActionsMenu(
  BuildContext context, {
  required Rect anchor,
  required List<String> reactions,
  required String Function(String emoji) reactionLabel,
  required ValueChanged<String> onReact,
  required List<MessageMenuAction> actions,
  ReceiptsMode receiptsMode = ReceiptsMode.none,
  Future<MessageReceipts?>? receipts,
  bool showReactions = false,
  String? accountId,
  String? knownMyReaction,
}) {
  HapticFeedback.selectionClick();
  var snapshot = MessageMenuSnapshot._take(anchor);
  // Convert the bubble rect from global to the dialog overlay's coordinates so
  // the sharp "hole" always lines up with the bubble.
  final overlayBox = Navigator.of(
    context,
    rootNavigator: true,
  ).overlay?.context.findRenderObject();
  if (overlayBox is RenderBox && overlayBox.hasSize) {
    anchor = Rect.fromPoints(
      overlayBox.globalToLocal(anchor.topLeft),
      overlayBox.globalToLocal(anchor.bottomRight),
    );
    if (snapshot != null) {
      snapshot = MessageMenuSnapshot._(
        snapshot.image,
        Rect.fromPoints(
          overlayBox.globalToLocal(snapshot.rect.topLeft),
          overlayBox.globalToLocal(snapshot.rect.bottomRight),
        ),
      );
    }
  }
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 190),
    pageBuilder: (dialogContext, animation, _) => _MessageMenuLayer(
      animation: animation,
      anchor: anchor,
      snapshot: snapshot,
      reactions: reactions,
      reactionLabel: reactionLabel,
      onReact: onReact,
      actions: actions,
      receiptsMode: receiptsMode,
      receipts: receipts,
      showReactions: showReactions,
      accountId: accountId,
      knownMyReaction: knownMyReaction,
    ),
  );
}

class _MessageMenuLayer extends StatefulWidget {
  const _MessageMenuLayer({
    required this.animation,
    required this.anchor,
    required this.snapshot,
    required this.reactions,
    required this.reactionLabel,
    required this.onReact,
    required this.actions,
    required this.receiptsMode,
    required this.receipts,
    required this.showReactions,
    required this.accountId,
    required this.knownMyReaction,
  });

  final Animation<double> animation;
  final Rect anchor;
  final MessageMenuSnapshot? snapshot;
  final List<String> reactions;
  final String Function(String emoji) reactionLabel;
  final ValueChanged<String> onReact;
  final List<MessageMenuAction> actions;
  final ReceiptsMode receiptsMode;
  final Future<MessageReceipts?>? receipts;
  final bool showReactions;
  final String? accountId;
  final String? knownMyReaction;

  static const double _barHeight = 48;
  static const double _emojiSlot = 42;
  static const double _rowHeight = 46;
  static const double _menuWidth = 250;
  static const double _menuPadding = 6;
  static const double _gap = 8;
  static const double _edge = 10;
  static const double _bubbleRadius = 16;

  @override
  State<_MessageMenuLayer> createState() => _MessageMenuLayerState();
}

class _MessageMenuLayerState extends State<_MessageMenuLayer> {
  // null = the normal action list; otherwise the detail card on that tab.
  ReceiptsTab? _openTab;
  bool get _showReaders => _openTab != null;

  @override
  void dispose() {
    widget.snapshot?.image.dispose();
    super.dispose();
  }

  Animation<double> get animation => widget.animation;
  Rect get anchor => widget.anchor;
  List<String> get reactions => widget.reactions;
  List<MessageMenuAction> get actions => widget.actions;

  static const double _barHeight = _MessageMenuLayer._barHeight;
  static const double _emojiSlot = _MessageMenuLayer._emojiSlot;
  static const double _rowHeight = _MessageMenuLayer._rowHeight;
  static const double _menuWidth = _MessageMenuLayer._menuWidth;
  static const double _menuPadding = _MessageMenuLayer._menuPadding;
  static const double _gap = _MessageMenuLayer._gap;
  static const double _edge = _MessageMenuLayer._edge;
  static const double _bubbleRadius = _MessageMenuLayer._bubbleRadius;
  static const double _bandHeight = 6;

  void _close(BuildContext context) => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MessageReceipts?>(
      future: widget.receipts,
      builder: (context, snapshot) => _buildLayer(
        context,
        snapshot.data,
        snapshot.connectionState == ConnectionState.waiting,
      ),
    );
  }

  Widget _buildLayer(
    BuildContext context,
    MessageReceipts? receipts,
    bool receiptsLoading,
  ) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final top = media.padding.top + _edge;
    final bottom =
        size.height -
        math.max(media.padding.bottom, media.viewInsets.bottom) -
        _edge;

    final reactors = receipts?.reactions ?? const <MessageReactor>[];
    final canShowReactions =
        widget.showReactions && (receipts?.reactionsAvailable ?? true);
    final isDirect = widget.receiptsMode == ReceiptsMode.direct;
    // One row only: once somebody reacted, "seen" and "reactions" merge into
    // a single "2/7 Reactions" row; its detail card switches between both.
    // A private chat keeps its "seen at" row next to the reactions row.
    final combinedRow = canShowReactions && reactors.isNotEmpty;
    final hasHeader =
        widget.receiptsMode != ReceiptsMode.none && (isDirect || !combinedRow);
    final hasReactionsRow =
        combinedRow ||
        (canShowReactions &&
            receiptsLoading &&
            widget.receiptsMode == ReceiptsMode.none);
    final headerExtra =
        (hasHeader ? ReceiptsHeader.height + _bandHeight : 0.0) +
        (hasReactionsRow ? ReactionsHeader.height + _bandHeight : 0.0);
    final menuHeight =
        actions.length * _rowHeight + _menuPadding * 2 + headerExtra;
    final barWidth = math.min(
      size.width - _edge * 2,
      reactions.length * _emojiSlot + 16,
    );
    final menuWidth = math.min(size.width - _edge * 2, _menuWidth);

    final a = Rect.fromLTRB(
      anchor.left,
      anchor.top.clamp(top, bottom).toDouble(),
      anchor.right,
      anchor.bottom.clamp(top, bottom).toDouble(),
    );

    // Menus hug the outer edge of the bubble: right half → right aligned.
    final alignEnd = a.center.dx > size.width / 2;
    double leftFor(double width) => (alignEnd ? a.right - width : a.left)
        .clamp(_edge, math.max(_edge, size.width - width - _edge))
        .toDouble();

    final spaceAbove = a.top - top;
    final spaceBelow = bottom - a.bottom;
    final unitHeight = _barHeight + _gap + menuHeight;
    final available = bottom - top;
    // Smallest card worth showing (two rows); anything taller scrolls.
    final minCard = math.min(menuHeight, _rowHeight * 2 + _menuPadding * 2);
    final fullyVisible = anchor.top >= top && anchor.bottom <= bottom;

    double barTop;
    double menuTop;
    // How far the message itself is slid so bar + message + card all fit.
    var shift = 0.0;
    if (spaceAbove >= _barHeight + _gap && spaceBelow >= menuHeight + _gap) {
      barTop = a.top - _gap - _barHeight;
      menuTop = a.bottom + _gap;
    } else if (widget.snapshot != null &&
        fullyVisible &&
        _barHeight + _gap + a.height + _gap + minCard <= available) {
      // Short screen: slide the message (Telegram style) so the reaction bar,
      // the message and the action card are all visible together.
      final total = math.min(
        _barHeight + _gap + a.height + _gap + menuHeight,
        available,
      );
      final blockTop = (a.top - _gap - _barHeight)
          .clamp(top, bottom - total)
          .toDouble();
      barTop = blockTop;
      shift = blockTop + _barHeight + _gap - a.top;
      menuTop = blockTop + _barHeight + _gap + a.height + _gap;
    } else {
      double unitTop;
      if (spaceBelow >= unitHeight + _gap) {
        unitTop = a.bottom + _gap;
      } else if (spaceAbove >= unitHeight + _gap) {
        unitTop = a.top - _gap - unitHeight;
      } else {
        unitTop = math.max(top, bottom - unitHeight);
      }
      barTop = unitTop;
      menuTop = unitTop + _barHeight + _gap;
    }
    // The card never runs past the bottom edge; it scrolls instead.
    final menuMax = math.max(0.0, bottom - menuTop);

    // When the readers list is open the card may need more room.
    final readers = receipts?.readers ?? const <MessageReader>[];
    final showSeenTab =
        widget.receiptsMode == ReceiptsMode.group && readers.isNotEmpty;
    final panelRows = math.max(readers.length, reactors.length);
    final panelHeight = math.min(
      ReadersPanel.backRowHeight +
          (showSeenTab && reactors.isNotEmpty ? ReadersPanel.tabsHeight : 0) +
          _bandHeight +
          math.min(panelRows, 6) * ReadersPanel.rowHeight +
          8,
      math.max(0.0, bottom - top),
    );
    final readersTop = menuTop
        .clamp(top, math.max(top, bottom - panelHeight))
        .toDouble();
    final cardTop = _showReaders ? readersTop : menuTop;

    final xAlign = alignEnd ? 1.0 : -1.0;
    final scheme = Theme.of(context).colorScheme;
    final surface = scheme.surfaceContainerHigh;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => _close(context),
      },
      child: Focus(
        autofocus: true,
        child: Stack(
          children: [
            // Dim + blur everything except the tapped bubble.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _close(context),
                // No FadeTransition here: an opacity layer would limit what
                // BackdropFilter can sample. Animate sigma/alpha instead.
                child: AnimatedBuilder(
                  animation: animation,
                  builder: (context, _) {
                    final t = animation.value.clamp(0.0, 1.0);
                    // With a snapshot the whole screen is blurred and the
                    // sharp bubble is painted on top; otherwise fall back to
                    // punching a hole in the blur.
                    final blur = BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 5 * t, sigmaY: 5 * t),
                      child: ColoredBox(
                        color: Colors.black.withValues(alpha: 0.28 * t),
                      ),
                    );
                    return widget.snapshot == null
                        ? ClipPath(
                            clipper: _BubbleHoleClipper(a, _bubbleRadius),
                            child: blur,
                          )
                        : blur;
                  },
                ),
              ),
            ),
            // The tapped message, sharp, exactly where it was.
            if (widget.snapshot != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: animation,
                    builder: (context, _) {
                      final dy =
                          shift *
                          Curves.easeOutCubic.transform(
                            animation.value.clamp(0.0, 1.0),
                          );
                      final offset = Offset(0, dy);
                      return CustomPaint(
                        painter: _SnapshotPainter(
                          widget.snapshot!.image,
                          widget.snapshot!.rect.shift(offset),
                          a.shift(offset),
                        ),
                      );
                    },
                  ),
                ),
              ),
            // Quick reactions.
            Positioned(
              top: barTop,
              left: leftFor(barWidth),
              width: barWidth,
              height: _barHeight,
              child: IgnorePointer(
                ignoring: _showReaders,
                child: AnimatedOpacity(
                  opacity: _showReaders ? 0 : 1,
                  duration: const Duration(milliseconds: 150),
                  child: FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      alignment: Alignment(xAlign, 1),
                      scale: animation.drive(
                        Tween<double>(
                          begin: 0.8,
                          end: 1,
                        ).chain(CurveTween(curve: Curves.easeOutBack)),
                      ),
                      child: Material(
                        color: surface,
                        elevation: 8,
                        shadowColor: Colors.black54,
                        shape: const StadiumBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            for (var i = 0; i < reactions.length; i++)
                              _ReactionButton(
                                emoji: reactions[i],
                                label: widget.reactionLabel(reactions[i]),
                                animation: animation,
                                delay: 0.15 + i * 0.05,
                                selected:
                                    reactions[i] ==
                                    (receipts?.myReaction ??
                                        widget.knownMyReaction),
                                onTap: () {
                                  _close(context);
                                  widget.onReact(reactions[i]);
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Actions (or the list of readers).
            AnimatedPositioned(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              top: cardTop,
              left: leftFor(menuWidth),
              width: menuWidth,
              child: FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  alignment: Alignment(xAlign, -1),
                  scale: animation.drive(
                    Tween<double>(
                      begin: 0.85,
                      end: 1,
                    ).chain(CurveTween(curve: Curves.easeOutCubic)),
                  ),
                  child: Material(
                    color: surface,
                    elevation: 8,
                    shadowColor: Colors.black54,
                    borderRadius: BorderRadius.circular(AppRadius.surface),
                    clipBehavior: Clip.antiAlias,
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: _showReaders
                          ? ReadersPanel(
                              readers: readers,
                              reactions: reactors,
                              initialTab: _openTab!,
                              showSeenTab: showSeenTab,
                              accountId: widget.accountId,
                              maxHeight: panelHeight,
                              onBack: () => setState(() => _openTab = null),
                            )
                          : ConstrainedBox(
                              constraints: BoxConstraints(maxHeight: menuMax),
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (hasHeader) ...[
                                      ReceiptsHeader(
                                        mode: widget.receiptsMode,
                                        receipts: receipts,
                                        loading: receiptsLoading,
                                        onOpenReaders: () => setState(
                                          () => _openTab = ReceiptsTab.seen,
                                        ),
                                      ),
                                      Container(
                                        height: _bandHeight,
                                        color: scheme.onSurface.withValues(
                                          alpha: 0.06,
                                        ),
                                      ),
                                    ],
                                    if (hasReactionsRow) ...[
                                      if (reactors.isEmpty)
                                        const SizedBox(
                                          height: ReactionsHeader.height,
                                        )
                                      else
                                        ReactionsHeader(
                                          reactions: reactors,
                                          myReaction: receipts?.myReaction,
                                          seenCount:
                                              widget.receiptsMode ==
                                                  ReceiptsMode.group
                                              ? readers.length
                                              : null,
                                          onOpen: () => setState(
                                            () => _openTab =
                                                ReceiptsTab.reactions,
                                          ),
                                        ),
                                      Container(
                                        height: _bandHeight,
                                        color: scheme.onSurface.withValues(
                                          alpha: 0.06,
                                        ),
                                      ),
                                    ],
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: _menuPadding,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          for (final action in actions)
                                            _MenuRow(
                                              action: action,
                                              onTap: () {
                                                _close(context);
                                                action.onTap();
                                              },
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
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

class _ReactionButton extends StatelessWidget {
  const _ReactionButton({
    required this.emoji,
    required this.label,
    required this.animation,
    required this.delay,
    required this.selected,
    required this.onTap,
  });

  final bool selected;
  final String emoji;
  final String label;
  final Animation<double> animation;
  final double delay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: ScaleTransition(
        scale: animation.drive(
          CurveTween(
            curve: Interval(
              delay.clamp(0.0, 0.9).toDouble(),
              1,
              curve: Curves.easeOutBack,
            ),
          ),
        ),
        child: InkResponse(
          onTap: onTap,
          radius: 22,
          child: Container(
            width: _MessageMenuLayer._emojiSlot - 2,
            height: _MessageMenuLayer._emojiSlot - 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected
                  ? Theme.of(context).colorScheme.primary
                        .withValues(alpha: 0.22)
                  : null,
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.action, required this.onTap});

  final MessageMenuAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = action.destructive ? scheme.error : scheme.onSurface;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: _MessageMenuLayer._rowHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              AppIcon(
                action.icon,
                size: AppIconSize.md,
                color: action.destructive
                    ? scheme.error
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-screen rect with a rounded hole where the tapped bubble sits.
class _BubbleHoleClipper extends CustomClipper<Path> {
  const _BubbleHoleClipper(this.hole, this.radius);

  final Rect hole;
  final double radius;

  @override
  Path getClip(Size size) {
    return Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRRect(RRect.fromRectAndRadius(hole, Radius.circular(radius))),
    );
  }

  @override
  bool shouldReclip(covariant _BubbleHoleClipper old) =>
      old.hole != hole || old.radius != radius;
}
