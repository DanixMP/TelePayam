import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:university_messenger/core/widgets/messenger_mark.dart';
import 'package:university_messenger/features/settings/settings_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

/// The single-column layout shared by phone sign-in and the forms after it.
class AuthFormScaffold extends StatelessWidget {
  const AuthFormScaffold({
    required this.title,
    required this.description,
    required this.child,
    this.maxWidth = 360,
    super.key,
  });

  static const registrationWidth = 440.0;

  final String title;
  final String description;
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: theme.scaffoldBackgroundColor,
        scrolledUnderElevation: 0,
        actionsPadding: const EdgeInsetsDirectional.only(end: 12),
        actions: const [AuthSettingsButton()],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final gutter = constraints.maxWidth < 360 ? 16.0 : 24.0;
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                gutter,
                (constraints.maxHeight * 0.11).clamp(16.0, 112.0),
                gutter,
                32,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: ExcludeSemantics(child: MessengerMark(size: 88)),
                      ),
                      const SizedBox(height: 22),
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          description,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      child,
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class AuthSettingsButton extends StatelessWidget {
  const AuthSettingsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    icon: const AppIcon(Icons.settings_outlined),
    color: Theme.of(context).colorScheme.onSurfaceVariant,
    tooltip: context.l10n.settings,
    style: IconButton.styleFrom(minimumSize: const Size.square(48)),
    onPressed: () => context.push(SettingsScreen.path),
  );
}
