import 'dart:ui' show ImageFilter, SemanticsRole;

import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/config/app_config.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/swm_icon.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/calls/calls_feature.dart';
import 'package:university_messenger/features/services/services_routes.dart';
import 'package:university_messenger/features/settings/settings_screen.dart';
import 'package:university_messenger/features/television/television_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

/// Hosts the compact navigation island on the messenger's main destinations.
class MainShell extends ConsumerWidget {
  const MainShell({
    required this.child,
    required this.navigationPath,
    required this.isCallScreen,
    super.key,
  });

  final Widget child;
  final String? navigationPath;
  final bool isCallScreen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(authControllerProvider).state.account;
    final role = account?.role;
    final l10n = context.l10n;
    final destinations = <_NavigationDestination>[
      (
        path: '/home',
        label: l10n.chats,
        icon: 'message-circle',
        selectedIcon: 'message-circle-dots',
      ),
      if (role?.canChat == true)
        (
          path: '/home/find',
          label: l10n.contacts,
          icon: 'users',
          selectedIcon: 'users-more',
        ),
      if (role?.canUseUniversityServices == true)
        (
          path: ServiceRoutes.root,
          label: l10n.universityServices,
          icon: 'grid-4',
          selectedIcon: 'grid-4',
        ),
      if (AppConfig.tvSample && account?.status == AccountStatus.active)
        (
          path: TelevisionScreen.path,
          label: l10n.television,
          icon: 'screen',
          selectedIcon: 'screen',
        ),
      (
        path: SettingsScreen.path,
        label: l10n.settings,
        icon: 'settings',
        selectedIcon: 'settings',
      ),
    ];
    final selectedIndex = destinations.indexWhere(
      (destination) => destination.path == navigationPath,
    );
    final active = account?.status == AccountStatus.active;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom != 0;
    final curvedNavigation = ref.watch(
      settingsControllerProvider.select(
        (settings) => settings.curvedNavigation,
      ),
    );
    final showNavigation =
        selectedIndex >= 0 &&
        !(navigationPath == TelevisionScreen.path &&
            ref.watch(tvFullscreenProvider)) &&
        active &&
        MediaQuery.sizeOf(context).width < 900 &&
        !keyboardVisible;
    final call = active && role?.canChat == true
        ? ref.watch(
            callControllerProvider.select((controller) {
              final state = controller.state;
              final current = state.currentCall;
              return current?.isOngoing == true ? current : state.incomingCall;
            }),
          )
        : null;
    final showCall = call != null && !isCallScreen && !keyboardVisible;

    return Scaffold(
      // The inbox list uses Scaffold's bottom padding to clear the island.
      extendBody: showNavigation && !showCall && navigationPath == '/home',
      body: child,
      bottomNavigationBar: showNavigation || showCall
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showCall)
                  _CallBanner(
                    call: call,
                    incoming:
                        call.status == CallStatus.ringing &&
                        call.isIncomingFor(account?.id),
                    hasNavigation: showNavigation,
                  ),
                if (showNavigation)
                  curvedNavigation
                      ? _CurvedNavigation(
                          destinations: destinations,
                          selectedIndex: selectedIndex,
                        )
                      : _NavigationIsland(
                          destinations: destinations,
                          selectedIndex: selectedIndex,
                        ),
              ],
            )
          : null,
    );
  }
}

class _CallBanner extends StatelessWidget {
  const _CallBanner({
    required this.call,
    required this.incoming,
    required this.hasNavigation,
  });

  final CallSession call;
  final bool incoming;
  final bool hasNavigation;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      top: false,
      bottom: !hasNavigation,
      minimum: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: shadcn.Card(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: AppActionRow(
            padding: EdgeInsets.zero,
            leading: AppIcon(
              call.kind == CallKind.video
                  ? Icons.videocam_rounded
                  : Icons.call_rounded,
            ),
            title: Text(incoming ? l10n.callIncoming : l10n.callReturn),
            subtitle: Text(
              call.status == CallStatus.active
                  ? l10n.callActive
                  : l10n.callRinging,
            ),
            trailing: const AppIcon(Icons.navigate_next_rounded),
            onPressed: () => context.push<void>(
              incoming
                  ? CallRoutes.incomingLocation(callId: call.id)
                  : CallRoutes.active,
            ),
          ),
        ),
      ),
    );
  }
}

typedef _NavigationDestination = ({
  String path,
  String label,
  String icon,
  String selectedIcon,
});

class _CurvedNavigation extends StatelessWidget {
  const _CurvedNavigation({
    required this.destinations,
    required this.selectedIndex,
  });

  final List<_NavigationDestination> destinations;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      top: false,
      child: CurvedNavigationBar(
        index: selectedIndex,
        height: 60,
        backgroundColor: Colors.transparent,
        color: colors.surfaceContainerLow.withValues(
          alpha: isDark ? 0.55 : 0.7,
        ),
        buttonBackgroundColor: Color.alphaBlend(
          colors.primary.withValues(alpha: isDark ? 0.32 : 0.18),
          colors.surfaceContainerLow,
        ).withValues(alpha: 0.9),
        animationDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 450),
        animationCurve: Curves.easeInOutCubic,
        items: [
          for (var index = 0; index < destinations.length; index++)
            Tooltip(
              message: destinations[index].label,
              child: SwmIcon(
                selectedIndex == index
                    ? destinations[index].selectedIcon
                    : destinations[index].icon,
                size: AppIconSize.lg,
                color: selectedIndex == index
                    ? colors.primary
                    : colors.onSurfaceVariant,
              ),
            ),
        ],
        onTap: (index) => context.go(destinations[index].path),
      ),
    );
  }
}

class _NavigationIsland extends StatelessWidget {
  const _NavigationIsland({
    required this.destinations,
    required this.selectedIndex,
  });

  final List<_NavigationDestination> destinations;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;
    final highContrast = MediaQuery.highContrastOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final items = Row(
      children: [
        for (var index = 0; index < destinations.length; index++)
          Expanded(
            child: Column(
              children: [
                _NavigationItem(
                  destination: destinations[index],
                  selected: selectedIndex == index,
                ),
                // The icon button above already carries the semantics.
                GestureDetector(
                  excludeFromSemantics: true,
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context.go(destinations[index].path),
                  child: ExcludeSemantics(
                    child: Text(
                      destinations[index].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: AppTextSize.caption,
                        height: 1.3,
                        color: selectedIndex == index
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: Padding(
          padding: EdgeInsets.zero,
          child: Container(
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(),
            foregroundDecoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: highContrast ? colors.outline : colors.outlineVariant,
                ),
              ),
            ),
            child: BackdropFilter(
              enabled: !highContrast,
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: ColoredBox(
                color: colors.surfaceContainerLow.withValues(
                  alpha: highContrast ? 1 : 0.78,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Semantics(
                    role: SemanticsRole.tabBar,
                    container: true,
                    explicitChildNodes: true,
                    child: SizedBox(
                      height: 64,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final cellWidth =
                              constraints.maxWidth / destinations.length;
                          return TweenAnimationBuilder<double>(
                            key: ValueKey(destinations.length),
                            tween: Tween(end: selectedIndex.toDouble()),
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            child: items,
                            builder: (context, position, items) => Stack(
                              fit: StackFit.expand,
                              children: [
                                PositionedDirectional(
                                  start: (position + 0.5) * cellWidth - 24,
                                  width: 48,
                                  top: 0,
                                  height: 48,
                                  child: DecoratedBox(
                                    key: const ValueKey('navigation-indicator'),
                                    decoration: BoxDecoration(
                                      color: Color.alphaBlend(
                                        colors.primary.withValues(
                                          alpha: isDark ? 0.24 : 0.14,
                                        ),
                                        colors.surfaceContainerLow,
                                      ),
                                      border: highContrast
                                          ? Border.all(color: colors.primary)
                                          : null,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                                items!,
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavigationItem extends StatefulWidget {
  const _NavigationItem({required this.destination, required this.selected});

  final _NavigationDestination destination;
  final bool selected;

  @override
  State<_NavigationItem> createState() => _NavigationItemState();
}

class _NavigationItemState extends State<_NavigationItem> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = widget.selected
        ? colors.primary
        : colors.onSurfaceVariant;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 130);
    final destination = widget.destination;
    return MergeSemantics(
      child: Semantics(
        role: SemanticsRole.tab,
        selected: widget.selected,
        label: destination.label,
        child: Tooltip(
          message: destination.label,
          excludeFromSemantics: true,
          child: Center(
            child: MouseRegion(
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: foreground.withValues(alpha: _hovered ? 0.13 : 0),
                ),
                child: AppIconButton(
                  onPressed: () => context.go(destination.path),
                  icon: AnimatedScale(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    scale: _hovered ? 1.12 : 1,
                    child: SwmIcon(
                      widget.selected
                          ? destination.selectedIcon
                          : destination.icon,
                      size: AppIconSize.lg,
                      color: foreground,
                    ),
                  ),
                  style:
                      const shadcn.ButtonStyle.ghost(
                            shape: shadcn.ButtonShape.circle,
                            density: shadcn.ButtonDensity.icon,
                          )
                          .withForegroundColor(color: foreground)
                          .withBackgroundColor(hoverColor: Colors.transparent),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
