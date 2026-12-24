import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/config/app_config.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/inline_error.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/reports/reports.dart';
import 'package:university_messenger/features/settings/appearance_screen.dart';
import 'package:university_messenger/features/settings/experiments_screen.dart';
import 'package:university_messenger/features/settings/media_data_screen.dart';
import 'package:university_messenger/features/settings/privacy_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  static const path = '/settings';

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _saving = false;
  bool _saveFailed = false;
  bool _experimentsVisible = false;

  Future<void> _save(Future<void> Function() update) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await update();
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = ref.watch(settingsControllerProvider);
    final textTheme = Theme.of(context).textTheme;
    final account = ref.watch(authControllerProvider).state.account;
    final isActive = account?.status == AccountStatus.active;
    return Scaffold(
      appBar: IslandAppBar(
        title: Text(l10n.settings),
        leading: AppBackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(isActive ? '/home' : '/phone'),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (_saveFailed) ...[
                  InlineError(message: l10n.settingsSaveError),
                  const SizedBox(height: 16),
                ],
                Semantics(
                  header: true,
                  child: Text(l10n.language, style: textTheme.titleMedium),
                ),
                const SizedBox(height: 8),
                shadcn.Card(
                  theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (locale, label) in [
                        (const Locale('fa'), l10n.persian),
                        (const Locale('en'), l10n.english),
                      ])
                        AppActionRow(
                          title: Text(label),
                          selected: locale == settings.locale,
                          onPressed: _saving
                              ? null
                              : () => _save(() => settings.setLocale(locale)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                shadcn.Card(
                  theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
                  child: AppActionRow(
                    leading: const AppIcon(
                      shadcn.LucideIcons.palette,
                      size: AppIconSize.md,
                    ),
                    title: Text(l10n.appearance),
                    subtitle: Text(
                      themePresetLabel(l10n, settings.themePreset),
                    ),
                    trailing: const _SettingsArrow(),
                    onPressed: () => context.push(AppearanceScreen.path),
                  ),
                ),
                if (isActive) ...[
                  const SizedBox(height: 12),
                  shadcn.Card(
                    theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
                    child: AppActionRow(
                      leading: const AppIcon(
                        shadcn.LucideIcons.hardDrive,
                        size: AppIconSize.md,
                      ),
                      title: Text(l10n.mediaAndData),
                      subtitle: Text(l10n.mediaAndDataDescription),
                      trailing: const _SettingsArrow(),
                      onPressed: () => context.push(MediaDataScreen.path),
                    ),
                  ),
                  const SizedBox(height: 12),
                  shadcn.Card(
                    theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
                    child: AppActionRow(
                      leading: const AppIcon(
                        shadcn.LucideIcons.lock,
                        size: AppIconSize.md,
                      ),
                      title: Text(l10n.privacy),
                      trailing: const _SettingsArrow(),
                      onPressed: () => context.push(PrivacyScreen.path),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Semantics(
                    header: true,
                    child: Text(l10n.reports, style: textTheme.titleMedium),
                  ),
                  const SizedBox(height: 8),
                  shadcn.Card(
                    theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppActionRow(
                          leading: const AppIcon(
                            shadcn.LucideIcons.flag,
                            size: AppIconSize.md,
                          ),
                          title: Text(l10n.reportMyReportsTitle),
                          trailing: const _SettingsArrow(),
                          onPressed: () => context.push(MyReportsScreen.path),
                        ),
                        if (account?.role == UserRole.moderator)
                          AppActionRow(
                            leading: const AppIcon(
                              shadcn.LucideIcons.shield,
                              size: AppIconSize.md,
                            ),
                            title: Text(l10n.reportModerationQueue),
                            trailing: const _SettingsArrow(),
                            onPressed: () =>
                                context.push(ModeratorQueueScreen.path),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                Center(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onLongPress: () =>
                        setState(() => _experimentsVisible = true),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Text(
                        '${l10n.authBrandName} v${AppConfig.appVersion}',
                        style: textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_experimentsVisible) ...[
                  const SizedBox(height: 12),
                  shadcn.Card(
                    theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
                    child: AppActionRow(
                      leading: const AppIcon(
                        shadcn.LucideIcons.flaskConical,
                        size: AppIconSize.md,
                      ),
                      title: Text(l10n.experiments),
                      trailing: const _SettingsArrow(),
                      onPressed: () => context.push(ExperimentsScreen.path),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsArrow extends StatelessWidget {
  const _SettingsArrow();

  @override
  Widget build(BuildContext context) => AppIcon(
    Directionality.of(context) == TextDirection.rtl
        ? shadcn.LucideIcons.chevronLeft
        : shadcn.LucideIcons.chevronRight,
    size: AppIconSize.md,
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  );
}
