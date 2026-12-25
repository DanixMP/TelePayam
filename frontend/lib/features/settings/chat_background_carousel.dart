import 'dart:typed_data';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/app/theme/chat_background.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/chat_backdrop.dart';
import 'package:university_messenger/features/settings/card_carousel_physics.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class ChatBackgroundCarousel extends StatefulWidget {
  const ChatBackgroundCarousel({
    required this.selected,
    required this.customBytes,
    required this.onSelected,
    super.key,
  });

  final ChatBackground selected;
  final Uint8List? customBytes;
  final ValueChanged<ChatBackground> onSelected;

  @override
  State<ChatBackgroundCarousel> createState() => _ChatBackgroundCarouselState();
}

class _ChatBackgroundCarouselState extends State<ChatBackgroundCarousel> {
  final _scroll = ScrollController();
  static const _gap = 10.0;
  double _stride = 0;
  double _viewport = 0;

  List<_BackgroundItem> get _items => [
    for (final background in ChatBackground.values)
      if (background != ChatBackground.custom)
        _BackgroundItem(background: background),
    if (widget.customBytes != null)
      const _BackgroundItem(background: ChatBackground.custom, custom: true),
  ];

  int get _selectedIndex {
    final index = _items.indexWhere(
      (item) => item.background == widget.selected,
    );
    return index < 0 ? 0 : index;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _move(double offset, {bool animate = true}) {
    if (!_scroll.hasClients) return;
    final target = offset.clamp(0.0, _scroll.position.maxScrollExtent);
    if (!animate || MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(target);
    } else {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 210),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _revealSelection({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final margin = (_viewport - _stride + _gap) / 2;
      final leadingCards = (margin / _stride).round();
      _move((_selectedIndex - leadingCards) * _stride, animate: animate);
    });
  }

  @override
  void didUpdateWidget(ChatBackgroundCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected ||
        (oldWidget.customBytes == null) != (widget.customBytes == null)) {
      _revealSelection();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final behavior = ScrollConfiguration.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final items = _items;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (132 * scale)
            .clamp(112.0, 200.0)
            .clamp(0.0, constraints.maxWidth);
        if (_stride != width + _gap || _viewport != constraints.maxWidth) {
          _stride = width + _gap;
          _viewport = constraints.maxWidth;
          _revealSelection(animate: false);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                for (final step in [-1, 1])
                  ListenableBuilder(
                    listenable: _scroll,
                    builder: (context, _) {
                      final offset = _scroll.hasClients ? _scroll.offset : 0.0;
                      final max = items.length * _stride - _gap - _viewport;
                      final enabled = step < 0
                          ? offset > .5
                          : offset < max - .5;
                      final page = offset / _stride;
                      final next = step < 0
                          ? page.ceil() - 1
                          : page.floor() + 1;
                      return AppIconButton(
                        tooltip: step < 0
                            ? l10n.previousBackground
                            : l10n.nextBackground,
                        icon: AppIcon(
                          (step < 0) != rtl
                              ? Icons.chevron_left
                              : Icons.chevron_right,
                        ),
                        onPressed: enabled ? () => _move(next * _stride) : null,
                      );
                    },
                  ),
              ],
            ),
            ScrollConfiguration(
              behavior: behavior.copyWith(
                scrollbars: false,
                dragDevices: {...behavior.dragDevices, PointerDeviceKind.mouse},
              ),
              child: SingleChildScrollView(
                controller: _scroll,
                physics: MediaQuery.disableAnimationsOf(context)
                    ? null
                    : CardCarouselPhysics(_stride),
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: _gap,
                  children: [
                    for (final item in items)
                      SizedBox(
                        width: width,
                        child: _BackgroundCard(
                          key: ValueKey(
                            item.custom
                                ? 'chat-background-custom'
                                : 'chat-background-${item.background.name}',
                          ),
                          background: item.background,
                          customBytes: item.custom ? widget.customBytes : null,
                          selected: item.background == widget.selected,
                          onTap: () => widget.onSelected(item.background),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BackgroundItem {
  const _BackgroundItem({required this.background, this.custom = false});

  final ChatBackground background;
  final bool custom;
}

class _BackgroundCard extends StatelessWidget {
  const _BackgroundCard({
    required this.background,
    required this.customBytes,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final ChatBackground background;
  final Uint8List? customBytes;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final custom = background == ChatBackground.custom;
    final Widget thumbnail;
    if (custom && customBytes != null) {
      thumbnail = Image.memory(
        customBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => ColoredBox(
          color: colors.surfaceContainerHighest,
          child: Center(
            child: AppIcon(
              Icons.broken_image_outlined,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      );
    } else {
      thumbnail = ChatBackdrop(
        background: background,
        child: const SizedBox.expand(),
      );
    }
    return Semantics(
      selected: selected,
      button: true,
      label: custom ? l10n.customBackground : l10n.chatBackground,
      child: Material(
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: AspectRatio(
              aspectRatio: 4 / 5,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ExcludeSemantics(child: thumbnail),
                    PositionedDirectional(
                      top: 6,
                      end: 6,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: selected
                              ? colors.primary
                              : colors.surface.withValues(alpha: .82),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? colors.primary
                                : colors.outlineVariant,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: AppIcon(
                            selected
                                ? Icons.check_rounded
                                : Icons.circle_outlined,
                            size: AppIconSize.xs,
                            color: selected
                                ? colors.onPrimary
                                : colors.onSurfaceVariant,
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
      ),
    );
  }
}
