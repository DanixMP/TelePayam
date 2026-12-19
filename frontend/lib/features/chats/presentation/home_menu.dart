import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_switch_row.dart';
import 'package:university_messenger/core/widgets/messenger_mark.dart';
import 'package:university_messenger/core/widgets/radial_action_button.dart';
import 'package:university_messenger/features/admin/admin_screen.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/calls/calls_feature.dart';
import 'package:university_messenger/features/people/profile_screen.dart';
import 'package:university_messenger/features/services/services_routes.dart';
import 'package:university_messenger/features/settings/appearance_screen.dart';
import 'package:university_messenger/features/settings/settings_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

class HomeMenu extends ConsumerWidget {
  const HomeMenu({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final button = context.findRenderObject()! as RenderBox;
    final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
    final anchor = button.localToGlobal(
      button.size.center(Offset.zero),
      ancestor: overlay,
    );
    final l10n = context.l10n;
    final account = ref.read(authControllerProvider).state.account;
    final role = account?.role;
    final router = GoRouter.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final profile = (
      icon: Icons.account_circle_outlined,
      label: l10n.myProfile,
      run: () => router.push<void>(ProfileScreen.path),
    );
    final appearance = (
      icon: shadcn.LucideIcons.palette,
      label: l10n.appearance,
      run: () => router.push<void>(AppearanceScreen.path),
    );
    final preferences = (
      icon: Icons.settings_outlined,
      label: l10n.settings,
      run: () => router.push<void>(SettingsScreen.path),
    );
    final calls = (
      icon: Icons.call_outlined,
      label: l10n.callHistory,
      run: () => router.push<void>(CallRoutes.history),
    );
    final _MenuAction? saved = role?.canChat == true && account != null
        ? (
            icon: Icons.bookmark_border_rounded,
            label: l10n.savedMessages,
            run: () async {
              final id = await ref
                  .read(chatRepositoryProvider)
                  .openDm(account.id);
              if (!context.mounted) return;
              if (isWide) {
                router.go('/home/chat/$id');
              } else {
                unawaited(router.push<void>('/home/chat/$id'));
              }
            },
          )
        : null;
    final _MenuAction? services = role?.canUseUniversityServices == true
        ? (
            icon: Icons.account_balance_outlined,
            label: l10n.universityServices,
            run: () => router.push<void>(ServiceRoutes.root),
          )
        : null;
    final entries = <_MenuAction>[
      profile,
      (
        icon: Icons.chat_bubble_outline_rounded,
        label: l10n.chats,
        run: () => router.go('/home'),
      ),
      ?saved,
      if (role?.canChat == true)
        (
          icon: Icons.alternate_email,
          label: l10n.findById,
          run: () => router.push<void>('/home/find'),
        ),
      (
        icon: Icons.explore_outlined,
        label: l10n.discoverCommunities,
        run: () => router.push<void>('/home/communities'),
      ),
      if (role == UserRole.student || role == UserRole.professor)
        (
          icon: Icons.add_box_outlined,
          label: role == UserRole.student
              ? l10n.createGroupOrChannel
              : l10n.createChannel,
          run: () => router.push<void>('/home/communities/create'),
        ),
      ?services,
      if (role?.isAdmin == true)
        (
          icon: Icons.admin_panel_settings_outlined,
          label: l10n.adminPanel,
          run: () => router.push<void>(AdminScreen.path),
        ),
      calls,
      preferences,
      appearance,
    ];
    final logout = (
      icon: Icons.logout_rounded,
      label: l10n.logout,
      run: () => ref.read(authControllerProvider).logout(),
    );
    final selected = await showGeneralDialog<_MenuAction>(
      context: context,
      barrierDismissible: true,
      barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: .32),
      barrierLabel: l10n.dismiss,
      requestFocus: true,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, _) => Stack(
        fit: StackFit.expand,
        children: [
          // Blur the page behind the menu so the logo and the actions stand
          // out. Tapping the blurred area still dismisses the menu.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(dialogContext).pop(),
              child: AnimatedBuilder(
                animation: animation,
                builder: (context, _) {
                  final t = animation.value.clamp(0.0, 1.0);
                  return BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10 * t, sigmaY: 10 * t),
                    child: const SizedBox.expand(),
                  );
                },
              ),
            ),
          ),
          _MenuOverlay(
            anchor: anchor,
            animation: animation,
            quickLinks: [
              profile,
              saved ?? services ?? calls,
              appearance,
              preferences,
            ],
            entries: entries,
            logout: logout,
          ),
        ],
      ),
      transitionBuilder: (_, _, _, child) => child,
    );
    if (selected == null || !context.mounted) return;
    try {
      await selected.run();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizedApiError(l10n, apiErrorCode(error)))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppIconButton(
    tooltip: context.l10n.chatNavigation,
    onPressed: () => _open(context, ref),
    icon: const AppIcon(shadcn.LucideIcons.menu, size: AppIconSize.lg),
  );
}

typedef _MenuAction = ({
  IconData icon,
  String label,
  FutureOr<void> Function() run,
});

class _MenuOverlay extends ConsumerStatefulWidget {
  const _MenuOverlay({
    required this.anchor,
    required this.animation,
    required this.quickLinks,
    required this.entries,
    required this.logout,
  });

  final Offset anchor;
  final Animation<double> animation;
  final List<_MenuAction> quickLinks;
  final List<_MenuAction> entries;
  final _MenuAction logout;

  @override
  ConsumerState<_MenuOverlay> createState() => _MenuOverlayState();
}

class _MenuOverlayState extends ConsumerState<_MenuOverlay>
    with SingleTickerProviderStateMixin {
  static const _panelIconSize = AppIconSize.md;
  late final _moreAnimation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 150),
  );
  bool _showAll = false;
  bool _savingTheme = false;
  bool _themeFailed = false;

  @override
  void dispose() {
    _moreAnimation.dispose();
    super.dispose();
  }

  void _openMore() {
    setState(() => _showAll = true);
    if (MediaQuery.disableAnimationsOf(context)) {
      _moreAnimation.value = 1;
    } else {
      _moreAnimation.forward();
    }
  }

  void _select(_MenuAction action) => Navigator.pop(context, action);

  Future<void> _changeTheme(bool dark) async {
    setState(() {
      _savingTheme = true;
      _themeFailed = false;
    });
    try {
      await ref
          .read(settingsControllerProvider)
          .setThemeMode(dark ? ThemeMode.dark : ThemeMode.light);
    } catch (_) {
      if (mounted) setState(() => _themeFailed = true);
    } finally {
      if (mounted) setState(() => _savingTheme = false);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const actionSize = RadialActionButton.diameter;
      const inset = 12.0;
      final padding = MediaQuery.viewPaddingOf(context);
      final size = constraints.biggest;
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final anchor = Offset(
        widget.anchor.dx.clamp(
          padding.left + actionSize / 2,
          math.max(
            padding.left + actionSize / 2,
            size.width - padding.right - actionSize / 2,
          ),
        ),
        widget.anchor.dy.clamp(
          padding.top + actionSize / 2,
          math.max(
            padding.top + actionSize / 2,
            size.height - padding.bottom - actionSize / 2,
          ),
        ),
      );
      final roomInward = rtl
          ? anchor.dx - padding.left
          : size.width - padding.right - anchor.dx;
      final roomBelow = size.height - padding.bottom - anchor.dy;
      final radius = math.min(
        182.0,
        math.min(roomInward, roomBelow) - actionSize / 2 - inset,
      );
      final compact =
          radius < 172 || MediaQuery.textScalerOf(context).scale(14) > 23;
      final theme = Theme.of(context);
      final l10n = context.l10n;
      final panelTop = math.min(anchor.dy + 30, padding.top + 64);
      final panelAnimation = _moreAnimation.drive(
        CurveTween(curve: Curves.easeOutCubic),
      );
      return Stack(
        children: [
          if (_showAll || compact)
            PositionedDirectional(
              start: (rtl ? padding.right : padding.left) + inset,
              top: panelTop,
              width: math.min(
                308.0,
                size.width - padding.horizontal - inset * 2,
              ),
              child: FadeTransition(
                opacity: compact
                    ? const AlwaysStoppedAnimation(1.0)
                    : panelAnimation,
                child: SlideTransition(
                  position: compact
                      ? const AlwaysStoppedAnimation(Offset.zero)
                      : panelAnimation.drive(
                          Tween(
                            begin: const Offset(0, -.025),
                            end: Offset.zero,
                          ),
                        ),
                  child: Material(
                    color: theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.surface),
                      side: BorderSide(color: theme.colorScheme.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: math.max(
                          0,
                          size.height - panelTop - padding.bottom - inset,
                        ),
                      ),
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(6),
                        children: [
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            child: _MenuBrand(),
                          ),
                          const shadcn.Divider(),
                          for (final action in widget.entries)
                            AppActionRow(
                              leading: AppIcon(
                                action.icon,
                                size: _panelIconSize,
                              ),
                              title: Text(action.label),
                              onPressed: () => _select(action),
                            ),
                          const shadcn.Divider(),
                          _themeSwitch(context),
                          if (_themeFailed)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              child: Text(
                                l10n.settingsSaveError,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                          AppActionRow(
                            leading: AppIcon(
                              widget.logout.icon,
                              size: _panelIconSize,
                            ),
                            title: Text(widget.logout.label),
                            onPressed: () => _select(widget.logout),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (!compact) ...[
            if (!_showAll)
              PositionedDirectional(
                start: (rtl ? size.width - anchor.dx : anchor.dx) + 28,
                top: anchor.dy - 21,
                child: Material(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  color: theme.colorScheme.surface,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    child: _MenuBrand(),
                  ),
                ),
              ),
            AnimatedBuilder(
              animation: Listenable.merge([widget.animation, _moreAnimation]),
              builder: (context, _) {
                if (_moreAnimation.isCompleted) return const SizedBox.shrink();
                return ExcludeSemantics(
                  excluding: _showAll,
                  child: ExcludeFocus(
                    excluding: _showAll,
                    child: IgnorePointer(
                      ignoring: _showAll,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          for (final (index, action)
                              in widget.quickLinks.indexed)
                            _placeAction(
                              anchor,
                              radius,
                              rtl,
                              index,
                              actionSize,
                              RadialActionButton(
                                icon: action.icon,
                                label: action.label,
                                onPressed: () => _select(action),
                              ),
                            ),
                          _placeAction(
                            anchor,
                            radius,
                            rtl,
                            widget.quickLinks.length,
                            actionSize,
                            Transform.rotate(
                              angle: -math.pi / 2 * panelAnimation.value,
                              child: RadialActionButton(
                                icon: Icons.more_horiz,
                                label: l10n.moreNavigation,
                                onPressed: _openMore,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
          Positioned(
            left: anchor.dx - actionSize / 2,
            top: anchor.dy - actionSize / 2,
            child: RadialActionButton(
              icon: Icons.close,
              label: l10n.close,
              onPressed: () => Navigator.pop(context),
              autofocus: true,
            ),
          ),
        ],
      );
    },
  );

  Widget _themeSwitch(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final fixed = settings.effectiveFixedBrightness;
    final l10n = context.l10n;
    final description = switch (fixed) {
      Brightness.dark =>
        settings.themePreset == ThemePreset.custom
            ? l10n.customThemeModeDescription
            : l10n.oledModeDescription,
      Brightness.light =>
        settings.themePreset == ThemePreset.custom
            ? l10n.customThemeModeDescription
            : l10n.oledLightModeDescription,
      null => null,
    };
    return AppSwitchRow(
      leading: const AppIcon(Icons.dark_mode_outlined, size: _panelIconSize),
      title: Text(l10n.darkMode),
      subtitle: description == null ? null : Text(description),
      value: Theme.of(context).brightness == Brightness.dark,
      onChanged: fixed != null || _savingTheme ? null : _changeTheme,
    );
  }

  Widget _placeAction(
    Offset anchor,
    double radius,
    bool rtl,
    int index,
    double size,
    Widget button,
  ) {
    final angle = (.16 + index * .21) * math.pi / 2;
    final offset = Offset(
      math.cos(angle) * (rtl ? -radius : radius),
      math.sin(angle) * radius,
    );
    final progress = Curves.easeOutCubic.transform(widget.animation.value);
    final center =
        anchor + offset * progress * (1 - .12 * _moreAnimation.value);
    return Positioned(
      left: center.dx - size / 2,
      top: center.dy - size / 2,
      child: FadeTransition(
        opacity: widget.animation,
        child: Opacity(opacity: 1 - _moreAnimation.value, child: button),
      ),
    );
  }
}

class _MenuBrand extends StatelessWidget {
  const _MenuBrand();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      const ExcludeSemantics(child: MessengerMark(size: 36)),
      Text(
        'Telepayam',
        textDirection: TextDirection.ltr,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
    ],
  );
}
