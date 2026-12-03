import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/app_switch_row.dart';
import 'package:university_messenger/core/widgets/inline_error.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/people/profile_api.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  static const segment = 'privacy';
  static const path = '/settings/$segment';

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen> {
  bool _saving = false;
  bool _failed = false;

  Future<void> _save(String field, bool value) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await saveMyProfile(ref, changes: {field: value});
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = ref.watch(authControllerProvider).state.account?.profile;
    return Scaffold(
      appBar: IslandAppBar(title: Text(l10n.privacy)),
      body: profile == null
          ? null
          : SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      if (_failed) ...[
                        InlineError(message: l10n.settingsSaveError),
                        const SizedBox(height: 12),
                      ],
                      shadcn.Card(
                        theme: const shadcn.CardTheme(
                          padding: EdgeInsets.all(4),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppSwitchRow(
                              title: Text(l10n.hidePresence),
                              subtitle: Text(l10n.hidePresenceDescription),
                              value: profile.hidePresence,
                              onChanged: _saving
                                  ? null
                                  : (value) => _save('hide_presence', value),
                            ),
                            const shadcn.Divider(),
                            AppSwitchRow(
                              title: Text(l10n.shareBirthday),
                              subtitle: Text(l10n.shareBirthdayDescription),
                              value: profile.shareBirthday,
                              onChanged: _saving
                                  ? null
                                  : (value) => _save('share_birthday', value),
                            ),
                            const shadcn.Divider(),
                            AppSwitchRow(
                              title: Text(l10n.shareProfileMedia),
                              subtitle: Text(l10n.shareProfileMediaDescription),
                              value: profile.shareProfileMedia,
                              onChanged: _saving
                                  ? null
                                  : (value) =>
                                        _save('share_profile_media', value),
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
