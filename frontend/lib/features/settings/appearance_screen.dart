import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/app/theme/app_font.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/app/theme/app_text_scaler.dart';
import 'package:university_messenger/app/theme/app_theme.dart';
import 'package:university_messenger/app/theme/chat_background.dart';
import 'package:university_messenger/app/theme/custom_theme.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/chat_backdrop.dart';
import 'package:university_messenger/core/widgets/inline_error.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class AppearanceScreen extends ConsumerStatefulWidget {
  const AppearanceScreen({super.key});

  static const segment = 'appearance';
  static const path = '/settings/$segment';

  @override
  ConsumerState<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends ConsumerState<AppearanceScreen> {
  int? _sizeDraft;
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
    final settings = ref.watch(settingsControllerProvider);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final brightness = switch (settings.themeMode) {
      ThemeMode.system => MediaQuery.platformBrightnessOf(context),
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
    };
    final fixedBrightness = settings.effectiveFixedBrightness;
    final percent = _sizeDraft ?? settings.textSizePercent;
    final format = NumberFormat.percentPattern(l10n.localeName);
    final preview = _AppearanceSection(
      title: l10n.chatPreview,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: AppTextScaler(
            MediaQuery.textScalerOf(context),
            percent / settings.textSizePercent,
          ),
        ),
        child: const _ChatPreview(),
      ),
    );
    final textSize = _AppearanceSection(
      title: l10n.textSize,
      child: shadcn.Card(
        theme: const shadcn.CardTheme(padding: EdgeInsets.all(8)),
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 8),
                Expanded(child: Text(format.format(percent / 100))),
                TextButton(
                  onPressed:
                      _saving || percent == SettingsController.defaultTextSize
                      ? null
                      : () => _save(
                          () => settings.setTextSizePercent(
                            SettingsController.defaultTextSize,
                          ),
                        ),
                  child: Text(l10n.reset),
                ),
              ],
            ),
            Semantics(
              label: l10n.textSize,
              child: Slider(
                min: SettingsController.minTextSize.toDouble(),
                max: SettingsController.maxTextSize.toDouble(),
                divisions:
                    (SettingsController.maxTextSize -
                        SettingsController.minTextSize) ~/
                    5,
                value: percent.toDouble(),
                semanticFormatterCallback: (v) => format.format(v / 100),
                onChanged: _saving
                    ? null
                    : (v) => setState(() => _sizeDraft = v.round()),
                onChangeEnd: (v) async {
                  await _save(() => settings.setTextSizePercent(v.round()));
                  if (mounted) setState(() => _sizeDraft = null);
                },
              ),
            ),
          ],
        ),
      ),
    );
    final fonts = _AppearanceSection(
      title: l10n.appFont,
      child: _ChoiceGrid(
        minWidth: 124,
        children: [
          for (final font in AppFont.values)
            _AppearanceChoice(
              label: switch (font) {
                AppFont.vazirmatn => l10n.fontVazirmatn,
                AppFont.peyda => l10n.fontPeyda,
              },
              selected: settings.font == font,
              onPressed: () => _save(() => settings.setFont(font)),
              sample: Text(
                l10n.fontSample,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFamily: font.family,
                ),
              ),
            ),
        ],
      ),
    );
    final palettes = _AppearanceSection(
      title: l10n.colorThemes,
      child: _ChoiceGrid(
        minWidth: 144,
        children: [
          for (final preset in ThemePreset.values)
            _AppearanceChoice(
              selected: preset == settings.themePreset,
              label: themePresetLabel(l10n, preset),
              onPressed: () => _save(() {
                if (preset == ThemePreset.custom &&
                    settings.customTheme == null) {
                  // Picking Custom before tuning any color starts from the
                  // currently active theme so the switch is never a no-op.
                  final current = AppTheme.design(
                    settings.themePreset,
                    brightness,
                    custom: settings.customTheme,
                  ).colorScheme;
                  return settings.setCustomThemePalette(
                    CustomThemePalette.fromScheme(current),
                  );
                }
                return settings.setThemePreset(preset);
              }),
              sample: _PaletteSwatch(
                colors: AppTheme.design(
                  preset,
                  brightness,
                  custom: settings.customTheme,
                ).colorScheme,
              ),
            ),
        ],
      ),
    );
    final backgrounds = _AppearanceSection(
      title: l10n.chatBackground,
      child: _ChoiceGrid(
        minWidth: 94,
        children: [
          for (final background in ChatBackground.values)
            _AppearanceChoice(
              selected: background == settings.chatBackground,
              label: switch (background) {
                ChatBackground.plain => l10n.backgroundPlain,
                ChatBackground.dots => l10n.backgroundDots,
                ChatBackground.ripples => l10n.backgroundRipples,
              },
              onPressed: () =>
                  _save(() => settings.setChatBackground(background)),
              sample: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: ChatBackdrop(
                  background: background,
                  child: const SizedBox(width: double.infinity, height: 28),
                ),
              ),
            ),
        ],
      ),
    );
    final displayMode = _AppearanceSection(
      title: l10n.displayMode,
      child: shadcn.Card(
        theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (mode, icon, label) in [
              (ThemeMode.system, shadcn.LucideIcons.monitor, l10n.systemTheme),
              (ThemeMode.light, shadcn.LucideIcons.sun, l10n.lightTheme),
              (ThemeMode.dark, shadcn.LucideIcons.moon, l10n.darkTheme),
            ])
              AppActionRow(
                leading: AppIcon(icon, size: 18),
                title: Text(label),
                selected: mode == settings.effectiveThemeMode,
                onPressed: fixedBrightness != null
                    ? null
                    : () => _save(() => settings.setThemeMode(mode)),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 10),
              child: Text(
                switch (settings.themePreset) {
                  ThemePreset.telegramLight =>
                    l10n.telegramLightModeDescription,
                  ThemePreset.telegramDark => l10n.telegramDarkModeDescription,
                  ThemePreset.oledDark => l10n.oledModeDescription,
                  ThemePreset.oledLight => l10n.oledLightModeDescription,
                  ThemePreset.custom => l10n.customThemeModeDescription,
                  _ => l10n.systemThemeDescription,
                },
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Scaffold(
      appBar: IslandAppBar(title: Text(l10n.appearance)),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 820;
                return ListView(
                  padding: EdgeInsets.fromLTRB(
                    wide ? 32 : 16,
                    12,
                    wide ? 32 : 16,
                    32,
                  ),
                  children: [
                    if (_saveFailed) ...[
                      InlineError(message: l10n.settingsSaveError),
                      const SizedBox(height: 16),
                    ],
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 32,
                        children: [
                          Expanded(
                            child: Column(
                              spacing: 24,
                              children: [preview, textSize, fonts, backgrounds],
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Column(
                              spacing: 24,
                              children: [palettes, displayMode],
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        spacing: 24,
                        children: [
                          preview,
                          textSize,
                          fonts,
                          palettes,
                          backgrounds,
                          displayMode,
                        ],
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

String themePresetLabel(AppLocalizations l10n, ThemePreset preset) =>
    switch (preset) {
      ThemePreset.classic => l10n.themeClassic,
      ThemePreset.telegramLight => l10n.themeTelegramLight,
      ThemePreset.telegramDark => l10n.themeTelegramDark,
      ThemePreset.oledDark => l10n.themeOledDark,
      ThemePreset.oledLight => l10n.themeOledLight,
      ThemePreset.grayTones => l10n.themeGrayTones,
      ThemePreset.crimsonRose => l10n.themeCrimsonRose,
      ThemePreset.autumn => l10n.themeAutumn,
      ThemePreset.spring => l10n.themeSpring,
      ThemePreset.summer => l10n.themeSummer,
      ThemePreset.custom => l10n.themeCustom,
    };

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Semantics(
        header: true,
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
      child,
    ],
  );
}

class _ChoiceGrid extends StatelessWidget {
  const _ChoiceGrid({required this.minWidth, required this.children});

  final double minWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 8.0;
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns = ((constraints.maxWidth + gap) / (minWidth * scale + gap))
          .floor()
          .clamp(1, 3);
      final width = (constraints.maxWidth - (columns - 1) * gap) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class _AppearanceChoice extends StatelessWidget {
  const _AppearanceChoice({
    required this.label,
    required this.sample,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final Widget sample;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: shadcn.Button(
        style: selected
            ? const shadcn.ButtonStyle.secondary()
            : const shadcn.ButtonStyle.outline(),
        onPressed: onPressed,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            ExcludeSemantics(child: sample),
            Row(
              spacing: 4,
              children: [
                Expanded(child: Text(label)),
                AppIcon(
                  selected
                      ? shadcn.LucideIcons.circleCheck
                      : shadcn.LucideIcons.circle,
                  size: 15,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch({required this.colors});

  final shadcn.ColorScheme colors;

  @override
  Widget build(BuildContext context) => Container(
    height: 28,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: colors.border),
    ),
    child: Row(
      children: [
        Expanded(
          flex: 5,
          child: ColoredBox(
            color: colors.background,
            child: const SizedBox.expand(),
          ),
        ),
        Expanded(
          flex: 3,
          child: ColoredBox(
            color: colors.accent,
            child: const SizedBox.expand(),
          ),
        ),
        Expanded(
          flex: 2,
          child: ColoredBox(
            color: colors.primary,
            child: const SizedBox.expand(),
          ),
        ),
      ],
    ),
  );
}

class _ChatPreview extends StatelessWidget {
  const _ChatPreview();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget bubble(String message, {required bool mine}) => Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: ChatBackdrop.bubbleColor(context, mine: mine),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadius.bubble),
            topRight: const Radius.circular(AppRadius.bubble),
            bottomLeft: Radius.circular(
              mine ? AppRadius.bubble : AppRadius.bubbleTail,
            ),
            bottomRight: Radius.circular(
              mine ? AppRadius.bubbleTail : AppRadius.bubble,
            ),
          ),
        ),
        child: Text(
          message,
          style: TextStyle(
            color: ChatBackdrop.bubbleForeground(context, mine: mine),
          ),
        ),
      ),
    );
    return shadcn.Card(
      theme: const shadcn.CardTheme(
        padding: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),
      child: ChatBackdrop(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 16,
            children: [
              bubble(l10n.chatPreviewIncoming, mine: false),
              bubble(l10n.chatPreviewOutgoing, mine: true),
            ],
          ),
        ),
      ),
    );
  }
}
