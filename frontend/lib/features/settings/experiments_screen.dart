import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/app/theme/app_theme.dart';
import 'package:university_messenger/app/theme/custom_theme.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_dialog.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/app_switch_row.dart';
import 'package:university_messenger/core/widgets/chat_backdrop.dart';
import 'package:university_messenger/core/widgets/inline_error.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/chats/presentation/send_transition.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

/// Experimental feature toggles, reachable by holding the version label in
/// Settings.
class ExperimentsScreen extends ConsumerStatefulWidget {
  const ExperimentsScreen({super.key});

  static const segment = 'experiments';
  static const path = '/settings/$segment';

  @override
  ConsumerState<ExperimentsScreen> createState() => _ExperimentsScreenState();
}

class _ExperimentsScreenState extends ConsumerState<ExperimentsScreen>
    with SingleTickerProviderStateMixin {
  late final _preview = AnimationController(vsync: this, value: 1);

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  void _replay() {
    if (!mounted) return;
    final settings = ref.read(settingsControllerProvider);
    if (!settings.sendAnimation || MediaQuery.disableAnimationsOf(context)) {
      _preview.value = 1;
      return;
    }
    _preview.duration = SendTransition.duration(
      settings.sendAnimationStyle,
      settings.sendAnimationSpeed,
    );
    _preview.forward(from: 0);
  }

  bool _saving = false;
  bool _saveFailed = false;
  double? _speedDraft;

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

  Future<void> _exportColors() async {
    final l10n = context.l10n;
    final settings = ref.read(settingsControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final report = _colorReport(scheme, preset: settings.themePreset.name);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: Text(l10n.exportColors),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 360),
          child: SingleChildScrollView(
            child: SelectableText(
              report,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: AppTextSize.caption,
                height: 1.5,
              ),
            ),
          ),
        ),
        actions: [
          shadcn.GhostButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.close),
          ),
          shadcn.PrimaryButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.maybeOf(context);
              await Clipboard.setData(ClipboardData(text: report));
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              messenger?.showSnackBar(
                SnackBar(content: Text(l10n.colorsCopied)),
              );
            },
            child: Text(l10n.copy),
          ),
        ],
      ),
    );
  }

  Future<void> _pickColor({
    required String title,
    required Color current,
    required Future<void> Function(Color) onSave,
  }) async {
    final l10n = context.l10n;
    var draft = current;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AppDialog(
          title: Text(title),
          content: SizedBox(
            width: 320,
            height: 420,
            child: SingleChildScrollView(
              child: shadcn.ColorPicker(
                value: shadcn.ColorDerivative.fromColor(draft),
                onChanging: (value) =>
                    setDialogState(() => draft = value.toColor()),
                onChanged: (value) =>
                    setDialogState(() => draft = value.toColor()),
              ),
            ),
          ),
          actions: [
            shadcn.GhostButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancel),
            ),
            shadcn.PrimaryButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onSave(draft);
              },
              child: Text(l10n.done),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = ref.watch(settingsControllerProvider);
    final theme = Theme.of(context);
    final speed = _speedDraft ?? settings.sendAnimationSpeed;
    final customPalette =
        settings.customTheme ??
        CustomThemePalette.fromScheme(
          AppTheme.design(
            settings.themePreset,
            theme.brightness,
            custom: settings.customTheme,
          ).colorScheme,
        );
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
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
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
                      _SectionHeader(
                        title: l10n.sendMessageAnimation,
                        description: l10n.sendMessageAnimationDescription,
                      ),
                      _SendPreview(
                        animation: _preview,
                        style: settings.sendAnimationStyle,
                        onReplay:
                            settings.sendAnimation &&
                                !MediaQuery.disableAnimationsOf(context)
                            ? _replay
                            : null,
                      ),
                      for (final (style, label) in [
                        (SendAnimationStyle.off, l10n.sendAnimationOff),
                        (
                          SendAnimationStyle.fromButton,
                          l10n.sendAnimationFromButton,
                        ),
                        (SendAnimationStyle.fromBar, l10n.sendAnimationFromBar),
                        (
                          SendAnimationStyle.fromSide,
                          l10n.sendAnimationFromSide,
                        ),
                        (SendAnimationStyle.pop, l10n.sendAnimationPop),
                      ])
                        AppActionRow(
                          title: Text(label),
                          selected: settings.sendAnimationStyle == style,
                          onPressed: _saving
                              ? null
                              : () => _save(
                                  () => settings.setSendAnimationStyle(style),
                                ).then((_) => _replay()),
                        ),
                    ],
                  ),
                ),
                if (settings.sendAnimation) ...[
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
                            0,
                          ),
                          child: Row(
                            children: [
                              Expanded(child: Text(l10n.animationSpeed)),
                              Text(
                                '$speed×',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Slider(
                          value: speed,
                          min: 0.5,
                          max: 2,
                          divisions: 6,
                          onChanged: (value) =>
                              setState(() => _speedDraft = value),
                          onChangeEnd: (value) async {
                            await _save(
                              () => settings.setSendAnimationSpeed(value),
                            );
                            if (!mounted) return;
                            setState(() => _speedDraft = null);
                            _replay();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                shadcn.Card(
                  theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SectionHeader(
                        title: l10n.uiColorAdjustment,
                        description: l10n.uiColorAdjustmentDescription,
                      ),
                      for (final role in CustomThemeColor.values) ...[
                        if (role != CustomThemeColor.values.first)
                          const shadcn.Divider(),
                        _ColorOverrideRow(
                          label: _colorLabel(l10n, role),
                          color: customPalette.colorFor(role),
                          onPressed: () => _pickColor(
                            title: _colorLabel(l10n, role),
                            current: customPalette.colorFor(role),
                            onSave: (color) => _save(
                              () => settings.setCustomThemePalette(
                                customPalette.withColor(role, color),
                              ),
                            ),
                          ),
                        ),
                      ],
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Wrap(
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            shadcn.OutlineButton(
                              onPressed: settings.customTheme == null
                                  ? null
                                  : () => _save(settings.resetCustomTheme),
                              child: Text(l10n.resetCustomTheme),
                            ),
                            shadcn.SecondaryButton(
                              onPressed: _exportColors,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 6,
                                children: [
                                  const AppIcon(
                                    shadcn.LucideIcons.share,
                                    size: AppIconSize.sm,
                                  ),
                                  Text(l10n.exportColors),
                                ],
                              ),
                            ),
                          ],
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

class _SendPreview extends StatelessWidget {
  const _SendPreview({
    required this.animation,
    required this.style,
    required this.onReplay,
  });

  final Animation<double> animation;
  final SendAnimationStyle style;
  final VoidCallback? onReplay;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ChatBackdrop(
          child: SizedBox(
            height: 122,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final button = Rect.fromLTWH(rtl ? 8 : width - 56, 66, 48, 48);
                final field = Rect.fromLTWH(
                  rtl ? 64 : 12,
                  70,
                  (width - 76).clamp(0.0, width),
                  40,
                );
                final bubbleWidth = (width - 24).clamp(0.0, 136.0);
                final end = Rect.fromLTWH(
                  width - bubbleWidth - 12,
                  12,
                  bubbleWidth,
                  42,
                );
                return Stack(
                  children: [
                    Positioned.fromRect(
                      rect: field,
                      child: Material(
                        color: colors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(20),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: onReplay,
                          child: onReplay == null
                              ? null
                              : Center(
                                  child: Text(
                                    context.l10n.replaySendAnimation,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                    Positioned.fromRect(
                      rect: button,
                      child: IconButton.filled(
                        tooltip: context.l10n.replaySendAnimation,
                        onPressed: onReplay,
                        icon: AppIcon(
                          Icons.send_rounded,
                          size: AppIconSize.md,
                          color: onReplay == null
                              ? colors.onSurfaceVariant
                              : colors.onPrimary,
                        ),
                      ),
                    ),
                    IgnorePointer(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          SendTransition(
                            style: style,
                            animation: animation,
                            target: end,
                            field: field,
                            fieldColor: colors.surfaceContainerHigh,
                            button: button,
                            rightEdge: width,
                            child: Container(
                              decoration: BoxDecoration(
                                color: ChatBackdrop.bubbleColor(
                                  context,
                                  mine: true,
                                ),
                                borderRadius: BorderRadius.circular(18)
                                    .copyWith(
                                      bottomRight: const Radius.circular(4),
                                    ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  context.l10n.chatPreviewOutgoing,
                                  style: TextStyle(
                                    color: ChatBackdrop.bubbleForeground(
                                      context,
                                      mine: true,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorOverrideRow extends StatelessWidget {
  const _ColorOverrideRow({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppActionRow(
      leading: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
      ),
      title: Text(label),
      subtitle: Text(
        _hex(color),
        style: const TextStyle(fontFamily: 'monospace'),
      ),
      trailing: const AppIcon(
        shadcn.LucideIcons.chevronRight,
        size: AppIconSize.md,
      ),
      onPressed: onPressed,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          Text(
            description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

String _colorLabel(AppLocalizations l10n, CustomThemeColor role) =>
    switch (role) {
      CustomThemeColor.primary => l10n.colorPrimary,
      CustomThemeColor.onPrimary => l10n.colorOnPrimary,
      CustomThemeColor.accent => l10n.colorAccent,
      CustomThemeColor.onAccent => l10n.colorOnAccent,
      CustomThemeColor.background => l10n.colorBackground,
      CustomThemeColor.surface => l10n.colorSurface,
      CustomThemeColor.secondary => l10n.colorSecondarySurface,
      CustomThemeColor.foreground => l10n.colorForeground,
      CustomThemeColor.mutedForeground => l10n.colorMutedForeground,
      CustomThemeColor.border => l10n.colorBorder,
      CustomThemeColor.destructive => l10n.colorDestructive,
      CustomThemeColor.onDestructive => l10n.colorOnDestructive,
    };

String _hex(Color color) =>
    '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

String _colorReport(ColorScheme scheme, {required String preset}) {
  final entries = <(String, Color, String)>[
    (
      'primary',
      scheme.primary,
      'Navigation selection, send button, switches, links',
    ),
    ('onPrimary', scheme.onPrimary, 'Text and icons on primary'),
    ('primaryContainer', scheme.primaryContainer, 'Selected items, badges'),
    ('secondary', scheme.secondary, 'Accents'),
    ('surface', scheme.surface, 'Page background'),
    ('onSurface', scheme.onSurface, 'Main text and icons'),
    (
      'surfaceContainerLow',
      scheme.surfaceContainerLow,
      'Navigation island, composer bar',
    ),
    ('surfaceContainerHigh', scheme.surfaceContainerHigh, 'Cards, pinned bar'),
    ('onSurfaceVariant', scheme.onSurfaceVariant, 'Secondary text and icons'),
    ('outline', scheme.outline, 'Borders and dividers'),
    ('outlineVariant', scheme.outlineVariant, 'Subtle borders'),
    ('error', scheme.error, 'Errors and destructive actions'),
  ];
  final buffer = StringBuffer()
    ..writeln('TelePayam UI colors')
    ..writeln('Theme: $preset · ${scheme.brightness.name}');
  buffer.writeln();
  for (final (name, color, usage) in entries) {
    buffer.writeln('${name.padRight(22)}${_hex(color)}  $usage');
  }
  return buffer.toString().trimRight();
}
