import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_switch_row.dart';
import 'package:university_messenger/core/widgets/inline_error.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

/// Experimental feature toggles, reachable by holding the version label in
/// Settings.
class ExperimentsScreen extends ConsumerStatefulWidget {
  const ExperimentsScreen({super.key});

  static const segment = 'experiments';
  static const path = '/settings/$segment';

  @override
  ConsumerState<ExperimentsScreen> createState() => _ExperimentsScreenState();
}

class _ExperimentsScreenState extends ConsumerState<ExperimentsScreen> {
  bool _saving = false;
  bool _saveFailed = false;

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
    return Scaffold(
      appBar: IslandAppBar(title: Text(l10n.experiments)),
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
                Text(
                  l10n.experimentsDescription,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                shadcn.Card(
                  theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
                  child: AppSwitchRow(
                    title: Text(l10n.curvedNavigationBar),
                    subtitle: Text(l10n.curvedNavigationBarDescription),
                    value: settings.curvedNavigation,
                    onChanged: _saving
                        ? null
                        : (value) =>
                              _save(() => settings.setCurvedNavigation(value)),
                  ),
                ),
                const SizedBox(height: 12),
                shadcn.Card(
                  theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          12,
                          12,
                          12,
                          4,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            Text(
                              l10n.sendMessageAnimation,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              l10n.sendMessageAnimationDescription,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      for (final (style, label) in [
                        (SendAnimationStyle.off, l10n.sendAnimationOff),
                        (
                          SendAnimationStyle.fromButton,
                          l10n.sendAnimationFromButton,
                        ),
                        (SendAnimationStyle.fromBar, l10n.sendAnimationFromBar),
                      ])
                        AppActionRow(
                          title: Text(label),
                          selected: settings.sendAnimationStyle == style,
                          onPressed: _saving
                              ? null
                              : () => _save(
                                  () => settings.setSendAnimationStyle(style),
                                ),
                        ),
                    ],
                  ),
                ),
                if (_saving) ...[
                  const SizedBox(height: 12),
                  const shadcn.LinearProgressIndicator(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
