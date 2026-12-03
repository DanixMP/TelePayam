import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A Shadcn tab strip for a swipeable view using [DefaultTabController].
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
  void didUpdateWidget(AppTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tabs.length != _keys.length) {
      _keys = List.generate(widget.tabs.length, (_) => GlobalKey());
    }
    if (widget.index == oldWidget.index) return;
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
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: Semantics(
              role: SemanticsRole.tabBar,
              container: true,
              explicitChildNodes: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 4,
                children: [
                  for (var i = 0; i < widget.tabs.length; i++)
                    Semantics(
                      key: _keys[i],
                      role: SemanticsRole.tab,
                      selected: widget.index == i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: shadcn.Button(
                            style: const shadcn.ButtonStyle.outline()
                                .withBorderRadius(
                                  borderRadius: const BorderRadius.all(
                                    Radius.circular(28),
                                  ),
                                  hoverBorderRadius: const BorderRadius.all(
                                    Radius.circular(28),
                                  ),
                                  focusBorderRadius: const BorderRadius.all(
                                    Radius.circular(28),
                                  ),
                                )
                                .withPadding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 4,
                                  ),
                                )
                                .withBackgroundColor(
                                  color: widget.index == i
                                      ? colors.primaryContainer
                                      : colors.surfaceContainerLow,
                                  hoverColor: widget.index == i
                                      ? colors.primaryContainer
                                      : colors.surfaceContainerHighest,
                                )
                                .withForegroundColor(
                                  color: widget.index == i
                                      ? colors.onPrimaryContainer
                                      : colors.onSurfaceVariant,
                                ),
                            disableTransition: MediaQuery.disableAnimationsOf(
                              context,
                            ),
                            onPressed: () => widget.onChanged(i),
                            child: DefaultTextStyle.merge(
                              style: TextStyle(
                                fontSize: theme.textTheme.labelMedium?.fontSize,
                              ),
                              child: widget.tabs[i],
                            ),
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
