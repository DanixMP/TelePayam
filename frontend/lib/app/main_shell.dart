import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:university_messenger/features/settings/settings_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

/// Persistent shell for the authenticated messenger: every route inside it
/// shares the floating bottom navigation bar (Chats, Contacts, Settings,
/// Profile on compact screens) while the route page changes.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({
    required this.child,
    required this.initialIndex,
    super.key,
  });

  final Widget child;
  final int initialIndex;

  /// Maps a route location to a bottom navigation index, or -1 when the
  /// location does not belong to a navigation destination.
  static int indexFor(String location) {
    if (location == SettingsScreen.path) return 2;
    if (location == '/home/profile') return 3;
    if (location == '/home/find') return 1;
    if (location == '/home' ||
        location.startsWith('/home/chat/') ||
        location.startsWith('/home/communities') ||
        location.startsWith('/home/search') ||
        location.startsWith('/home/services') ||
        location.startsWith('/home/reports') ||
        location.startsWith('/home/moderation')) {
      return 0;
    }
    return -1;
  }

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  late int _index;
  String? _lastLocation;

  @override
  void initState() {
    super.initState();
    final uri = GoRouter.of(context).routeInformationProvider.value.uri;
    final resolved = MainShell.indexFor(uri.path);
    _index = resolved >= 0 ? resolved : widget.initialIndex;
  }

  @override
  void didUpdateWidget(covariant MainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final uri = GoRouter.of(context).routeInformationProvider.value.uri;
    final location = uri.path;
    if (location == _lastLocation) return;
    _lastLocation = location;
    final resolved = MainShell.indexFor(location);
    if (resolved >= 0) _index = resolved;
  }

  void _onItemTapped(int index) {
    setState(() => _index = index);
    switch (index) {
      case 0:
        context.go('/home');
      case 1:
        context.go('/home/find');
      case 2:
        context.go(SettingsScreen.path);
      case 3:
        context.go('/home/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: isWide
          ? null
          : SafeArea(
              minimum: const EdgeInsets.only(left: 14, right: 14, bottom: 14),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BottomNavigationBar(
                  currentIndex: _index,
                  onTap: _onItemTapped,
                  type: BottomNavigationBarType.fixed,
                  elevation: 6,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .surface
                      .withValues(alpha: 0.94),
                  selectedItemColor: Theme.of(context).colorScheme.primary,
                  unselectedItemColor:
                      Theme.of(context).colorScheme.onSurfaceVariant,
                  items: [
                    BottomNavigationBarItem(
                      icon: Icon(
                        _index == 0
                            ? Icons.chat_bubble_rounded
                            : Icons.chat_bubble_outline_rounded,
                      ),
                      label: l10n.chats,
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(
                        _index == 1 ? Icons.person_rounded : Icons.person_outline_rounded,
                      ),
                      label: l10n.contacts,
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(
                        _index == 2 ? Icons.settings : Icons.settings_outlined,
                      ),
                      label: l10n.settings,
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(
                        _index == 3 ? Icons.account_circle : Icons.account_circle_outlined,
                      ),
                      label: l10n.profile,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
