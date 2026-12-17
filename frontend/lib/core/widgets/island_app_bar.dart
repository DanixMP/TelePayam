import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

class IslandAppBar extends StatelessWidget implements PreferredSizeWidget {
  const IslandAppBar({
    required this.title,
    this.leading,
    this.actions = const [],
    this.bottom,
    this.stackTitle = false,
    super.key,
  });

  static const double height = 56;

  final Widget title;
  final Widget? leading;
  final List<Widget> actions;
  final PreferredSizeWidget? bottom;
  final bool stackTitle;

  double get _toolbarHeight => stackTitle ? height + 44 : height;

  @override
  Size get preferredSize =>
      Size.fromHeight(_toolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    final start =
        leading ??
        (route?.impliesAppBarDismissal == true
            ? route is PageRoute && route.fullscreenDialog
                  ? AppIconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      tooltip: context.l10n.close,
                      icon: const AppIcon(Icons.close),
                    )
                  : const AppBackButton()
            : null);
    return AppBar(
      automaticallyImplyLeading: false,
      centerTitle: true,
      excludeHeaderSemantics: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: _toolbarHeight,
      titleSpacing: 0,
      title: CenteredToolbar(
        stackWhenNarrow: stackTitle,
        leading: [if (start != null) ToolbarAction(child: start)],
        actions: [for (final action in actions) ToolbarAction(child: action)],
        title: ToolbarTitle(
          child: DefaultTextStyle.merge(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            child: title,
          ),
        ),
      ),
      bottom: bottom,
    );
  }
}

/// Keeps the title centered in its pane even when one side has more actions.
class CenteredToolbar extends StatelessWidget {
  const CenteredToolbar({
    required this.title,
    this.leading = const [],
    this.actions = const [],
    this.stackWhenNarrow = false,
    super.key,
  });

  final Widget title;
  final List<Widget> leading;
  final List<Widget> actions;
  final bool stackWhenNarrow;

  static bool needsStack(double width, int itemsOnOneSide) =>
      width - 2 * _inset - 2 * _sideWidth(itemsOnOneSide) < 128;

  static const _gap = 8.0;
  static const _inset = 12.0;

  static double _sideWidth(int count) =>
      count == 0 ? 0 : count * (ToolbarAction.size + _gap) - _gap;

  @override
  Widget build(BuildContext context) {
    final count = math.max(leading.length, actions.length);
    final gutter = _sideWidth(count);
    final start = Row(spacing: _gap, children: leading);
    final end = Row(
      spacing: _gap,
      mainAxisAlignment: MainAxisAlignment.end,
      children: actions,
    );
    final heading = Center(child: Semantics(header: true, child: title));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _inset),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (stackWhenNarrow &&
              needsStack(constraints.maxWidth + 2 * _inset, count)) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              spacing: _gap,
              children: [
                Row(children: [start, const Spacer(), end]),
                heading,
              ],
            );
          }
          final side = math.min(gutter, constraints.maxWidth / 2);
          return Row(
            children: [
              SizedBox(width: side, child: start),
              Expanded(child: heading),
              SizedBox(width: side, child: end),
            ],
          );
        },
      ),
    );
  }
}

class ToolbarIsland extends StatelessWidget {
  const ToolbarIsland({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shape = StadiumBorder(
      side: MediaQuery.highContrastOf(context)
          ? BorderSide(color: colors.outline)
          : BorderSide.none,
    );
    return Container(
      decoration: ShapeDecoration(color: Colors.transparent, shape: shape),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? child
          : shadcn.GhostButton(
              onPressed: onTap,
              density: shadcn.ButtonDensity.compact,
              disableTransition: MediaQuery.disableAnimationsOf(context),
              child: child,
            ),
    );
  }
}

class ToolbarAction extends StatelessWidget {
  const ToolbarAction({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  static const size = 48.0;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: ToolbarIsland(onTap: onTap, child: child),
  );
}

class ToolbarTitle extends StatelessWidget {
  const ToolbarTitle({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ToolbarIsland(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        child: Align(
          alignment: Alignment.center,
          widthFactor: 1,
          heightFactor: 1,
          child: child,
        ),
      ),
    ),
  );
}
