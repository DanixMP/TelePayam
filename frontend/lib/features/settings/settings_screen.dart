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
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/features/people/profile_screen.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/reports/reports.dart';
import 'package:university_messenger/features/settings/appearance_screen.dart';
import 'package:university_messenger/features/settings/experiments_screen.dart';
import 'package:university_messenger/features/settings/media_data_screen.dart';
import 'package:university_messenger/features/settings/privacy_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

/// Telegram-style coloured square behind a settings icon.
class _IconTile extends StatelessWidget {
  const _IconTile(this.icon, this.color);

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(8),
    ),
    child: AppIcon(icon, size: AppIconSize.md, color: Colors.white),
  );
}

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
                if (isActive && account != null) ...[
                  shadcn.Card(
                    theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
                    child: AppActionRow(
                      leading: ContactAvatar(
                        id: account.avatarId,
                        radius: 32,
                        fallback: CircleAvatar(
                          radius: 32,
                          child: Text(
                            account.displayName.isEmpty
                                ? '?'
                                : account.displayName.characters.first,
                          ),
                        ),
                      ),
                      title: Text(
                        account.displayName.isEmpty
                            ? account.phone
                            : account.displayName,
                        style: textTheme.titleLarge,
                      ),
                      subtitle: Text(
                        account.handle == null
                            ? account.phone
                            : '@${account.handle}',
                        textDirection: TextDirection.ltr,
                      ),
                      trailing: const _SettingsArrow(),
                      onPressed: () => context.push(ProfileScreen.path),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                const SizedBox(height: 20),
                shadcn.Card(
                  theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppActionRow(
                        leading: const _IconTile(
                          shadcn.LucideIcons.palette,
                          Color(0xFF7E57C2),
                        ),
                        title: Text(l10n.appearance),
                        subtitle: Text(
                          themePresetLabel(l10n, settings.themePreset),
                        ),
                        trailing: const _SettingsArrow(),
                        onPressed: () => context.push(AppearanceScreen.path),
                      ),
                      AppActionRow(
                        leading: const _IconTile(
                          shadcn.LucideIcons.globe,
                          Color(0xFF1E88E5),
                        ),
                        title: Text(l10n.language),
                        subtitle: Text(
                          settings.locale.languageCode == 'fa'
                              ? l10n.persian
                              : l10n.english,
                        ),
                        trailing: const _SettingsArrow(),
                        onPressed: _saving
                            ? null
                            : () async {
                                final locale = await showDialog<Locale>(
                                  context: context,
                                  builder: (context) => SimpleDialog(
                                    title: Text(l10n.language),
                                    children: [
                                      for (final (value, label) in [
                                        (const Locale('fa'), l10n.persian),
                                        (const Locale('en'), l10n.english),
                                      ])
                                        SimpleDialogOption(
                                          onPressed: () =>
                                              Navigator.pop(context, value),
                                          child: Text(label),
                                        ),
                                    ],
                                  ),
                                );
                                if (locale == null || !mounted) return;
                                await _save(() => settings.setLocale(locale));
                              },
                      ),
                      if (isActive) ...[
                        AppActionRow(
                          leading: const _IconTile(
                            shadcn.LucideIcons.hardDrive,
                            Color(0xFF2E8B57),
                          ),
                          title: Text(l10n.mediaAndData),
                          subtitle: Text(l10n.mediaAndDataDescription),
                          trailing: const _SettingsArrow(),
                          onPressed: () => context.push(MediaDataScreen.path),
                        ),
                        AppActionRow(
                          leading: const _IconTile(
                            shadcn.LucideIcons.lock,
                            Color(0xFF607D8B),
                          ),
                          title: Text(l10n.privacy),
                          trailing: const _SettingsArrow(),
                          onPressed: () => context.push(PrivacyScreen.path),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isActive) ...[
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
