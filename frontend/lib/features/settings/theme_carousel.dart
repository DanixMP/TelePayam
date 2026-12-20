import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/chat_backdrop.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

class ThemeCarousel extends StatefulWidget {
  const ThemeCarousel({
    required this.selected,
    required this.label,
    required this.theme,
    required this.onSelected,
    super.key,
  });

  final ThemePreset selected;
  final String Function(ThemePreset) label;
  final ThemeData Function(ThemePreset) theme;
  final ValueChanged<ThemePreset> onSelected;

  @override
  State<ThemeCarousel> createState() => _ThemeCarouselState();
}

class _ThemeCarouselState extends State<ThemeCarousel> {
  final _scroll = ScrollController();
  static const _gap = 10.0;
  double _stride = 0;
  double _viewport = 0;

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
      // Use the same stops as a drag so the row settles in one motion.
      final margin = (_viewport - _stride + _gap) / 2;
      final leadingCards = (margin / _stride).round();
      _move((widget.selected.index - leadingCards) * _stride, animate: animate);
    });
  }

  @override
  void didUpdateWidget(ThemeCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _revealSelection();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final behavior = ScrollConfiguration.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (150 * scale)
            .clamp(132.0, 240.0)
            .clamp(0.0, constraints.maxWidth);
        if (_stride != width + _gap || _viewport != constraints.maxWidth) {
          _stride = width + _gap;
          _viewport = constraints.maxWidth;
          _revealSelection(animate: false);
        }
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.colorThemes,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                for (final step in [-1, 1])
                  ListenableBuilder(
                    listenable: _scroll,
                    builder: (context, _) {
                      final offset = _scroll.hasClients ? _scroll.offset : 0.0;
                      final max =
                          ThemePreset.values.length * _stride -
                          _gap -
                          _viewport;
                      final enabled = step < 0
                          ? offset > .5
                          : offset < max - .5;
                      final page = offset / _stride;
                      final next = step < 0
                          ? page.ceil() - 1
                          : page.floor() + 1;
                      return AppIconButton(
                        tooltip: step < 0 ? l10n.previousTheme : l10n.nextTheme,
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
                    : _CardPhysics(_stride),
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: _gap,
                  children: [
                    for (final preset in ThemePreset.values)
                      SizedBox(
                        width: width,
                        child: _ThemeCard(
                          label: widget.label(preset),
                          data: widget.theme(preset),
                          selected: preset == widget.selected,
                          onTap: () => widget.onSelected(preset),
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

/// Settle on a complete card after a drag, with room to flick past several.
class _CardPhysics extends ScrollPhysics {
  const _CardPhysics(this.stride, {super.parent});

  final double stride;

  @override
  _CardPhysics applyTo(ScrollPhysics? ancestor) =>
      _CardPhysics(stride, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange || (position.atEdge && velocity == 0)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    final projected = position.pixels + velocity * .13;
    final target = (projected / stride).round() * stride;
    final max = position.maxScrollExtent;
    final snap = (projected - max).abs() < (projected - target).abs()
        ? max
        : target.clamp(0.0, max);
    if ((snap - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      snap,
      velocity,
      tolerance: tolerance,
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.label,
    required this.data,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final ThemeData data;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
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
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Theme(data: data, child: const _MiniChat()),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
                  child: Row(
                    spacing: 6,
                    children: [
                      Expanded(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: MediaQuery.textScalerOf(context)
                                .scale(40),
                          ),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ),
                        ),
                      ),
                      AppIcon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked,
                        size: AppIconSize.md,
                        color: selected ? colors.primary : colors.outline,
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

class _MiniChat extends StatelessWidget {
  const _MiniChat();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget line(double width, Color color) => Container(
      width: width,
      height: 4,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
    );
    Widget bubble(bool mine) => Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          color: ChatBackdrop.bubbleColor(context, mine: mine),
          border: Border.all(color: colors.outlineVariant, width: 0.6),
          borderRadius: BorderRadius.circular(10).copyWith(
            bottomLeft: Radius.circular(mine ? 10 : 2),
            bottomRight: Radius.circular(mine ? 2 : 10),
          ),
        ),
        child: line(
          mine ? 55 : 36,
          ChatBackdrop.bubbleForeground(
            context,
            mine: mine,
          ).withValues(alpha: .42),
        ),
      ),
    );
    return ExcludeSemantics(
      child: Column(
        children: [
          ColoredBox(
            color: colors.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                spacing: 7,
                children: [
                  SizedBox.square(
                    dimension: 16,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.primary,
                      ),
                    ),
                  ),
                  Flexible(child: line(44, colors.onSurface)),
                ],
              ),
            ),
          ),
          ChatBackdrop(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                spacing: 6,
                children: [bubble(false), bubble(true)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
