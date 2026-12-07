import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind, SemanticsRole;

import 'package:flutter/material.dart';

/// A flat tab strip for a swipeable view using [DefaultTabController].
///
/// The active tab is marked by colour and a straight underline, not by a
/// filled pill, so the bar reads as a section header rather than a group of
/// buttons.
class AppSwipeTabs extends StatelessWidget {
  const AppSwipeTabs({required this.tabs, super.key});

  final List<Widget> tabs;

  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => AppTabs(
        index: controller.index,
        onChanged: controller.animateTo,
        tabs: tabs,
      ),
    );
  }
}

class AppTabs extends StatefulWidget {
  const AppTabs({
    required this.index,
    required this.onChanged,
    required this.tabs,
    super.key,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final List<Widget> tabs;

  @override
  State<AppTabs> createState() => _AppTabsState();
}

class _AppTabsState extends State<AppTabs> {
  late List<GlobalKey> _keys = List.generate(
    widget.tabs.length,
    (_) => GlobalKey(),
  );

  @override
  void initState() {
    super.initState();
    if (widget.index != 0) _showSelectedTab();
  }

  @override
  void didUpdateWidget(AppTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tabs.length != _keys.length) {
      _keys = List.generate(widget.tabs.length, (_) => GlobalKey());
    }
    if (widget.index != oldWidget.index) _showSelectedTab();
  }

  void _showSelectedTab() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final tabContext = _keys[widget.index].currentContext;
      if (tabContext == null) return;
      Scrollable.ensureVisible(
        tabContext,
        alignment: 0.5,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final scrollBehavior = ScrollConfiguration.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = math.max(
            96.0,
            constraints.maxWidth / widget.tabs.length,
          );
          final scrollView = SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Semantics(
                role: SemanticsRole.tabBar,
                container: true,
                explicitChildNodes: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < widget.tabs.length; i++)
                      _TabItem(
                        key: _keys[i],
                        width: tabWidth,
                        selected: widget.index == i,
                        onTap: () => widget.onChanged(i),
                        child: widget.tabs[i],
                      ),
                  ],
                ),
              ),
            ),
          );
          return ScrollConfiguration(
            behavior: scrollBehavior.copyWith(
              dragDevices: {
                ...scrollBehavior.dragDevices,
                PointerDeviceKind.mouse,
              },
            ),
            child: scrollView,
          );
        },
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.width,
    required this.selected,
    required this.onTap,
    required this.child,
    super.key,
  });

  final double width;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = selected ? colors.primary : colors.onSurfaceVariant;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return Semantics(
      role: SemanticsRole.tab,
      selected: selected,
      child: SizedBox(
        width: width,
        height: 58,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.zero,
          splashFactory: InkSparkle.splashFactory,
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: IconTheme.merge(
                    data: IconThemeData(color: foreground, size: 20),
                    child: DefaultTextStyle.merge(
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: foreground,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      child: Center(child: child),
                    ),
                  ),
                ),
              ),
              AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                height: 3,
                color: selected ? colors.primary : Colors.transparent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
