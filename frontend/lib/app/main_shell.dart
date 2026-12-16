import 'dart:ui' show ImageFilter, SemanticsRole;

import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/calls/calls_feature.dart';
import 'package:university_messenger/features/people/profile_screen.dart';
import 'package:university_messenger/features/services/services_routes.dart';
import 'package:university_messenger/features/settings/settings_screen.dart';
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
        icon: Icons.chat_bubble_outline_rounded,
        selectedIcon: Icons.chat_bubble_rounded,
      ),
      if (role?.canChat == true)
        (
          path: '/home/find',
          label: l10n.contacts,
          icon: Icons.contacts_outlined,
          selectedIcon: Icons.contacts_rounded,
        ),
      if (role?.canUseUniversityServices == true)
        (
          path: ServiceRoutes.root,
          label: l10n.universityServices,
          icon: Icons.account_balance_outlined,
          selectedIcon: Icons.account_balance_rounded,
        ),
      (
        path: SettingsScreen.path,
        label: l10n.settings,
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings_rounded,
      ),
      (
        path: ProfileScreen.path,
        label: l10n.profile,
        icon: Icons.account_circle_outlined,
        selectedIcon: Icons.account_circle_rounded,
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
            leading: Icon(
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
            trailing: const Icon(Icons.navigate_next_rounded),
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
  IconData icon,
  IconData selectedIcon,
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
              child: Icon(
                selectedIndex == index
                    ? destinations[index].selectedIcon
                    : destinations[index].icon,
                size: 24,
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
    const radius = BorderRadius.all(Radius.circular(32));
    final isDark = colors.brightness == Brightness.dark;
    final highContrast = MediaQuery.highContrastOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final items = Row(
      children: [
        for (var index = 0; index < destinations.length; index++)
          Expanded(
            child: _NavigationItem(
              destination: destinations[index],
              selected: selectedIndex == index,
            ),
          ),
      ],
    );

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 12),
          child: Container(
            width: 312,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: colors.shadow.withValues(alpha: isDark ? 0.36 : 0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                  spreadRadius: -1,
                ),
              ],
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: highContrast ? colors.outline : colors.outlineVariant,
              ),
            ),
            child: BackdropFilter(
              enabled: !highContrast,
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: ColoredBox(
                color: colors.surfaceContainerLow.withValues(
                  alpha: highContrast ? 1 : 0.76,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Semantics(
                    role: SemanticsRole.tabBar,
                    container: true,
                    explicitChildNodes: true,
                    child: SizedBox(
                      height: 48,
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
                                  bottom: 0,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: Color.alphaBlend(
                                        colors.primary.withValues(
                                          alpha: isDark ? 0.24 : 0.14,
                                        ),
                                        colors.surfaceContainerLow,
                                      ),
                                      border: Border.all(
                                        color: colors.primary.withValues(
                                          alpha: highContrast ? 1 : 0.55,
                                        ),
                                      ),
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
        ? colors.onSurface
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
                    child: Icon(
                      widget.selected
                          ? destination.selectedIcon
                          : destination.icon,
                      size: 24,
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
