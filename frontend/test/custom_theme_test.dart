import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/app/theme/app_theme.dart';
import 'package:university_messenger/app/theme/custom_theme.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';

void main() {
  test('preset text and control colors remain legible in both modes', () {
    for (final preset in ThemePreset.values.where(
      (p) => p != ThemePreset.custom,
    )) {
      for (final mode in Brightness.values) {
        final scheme = AppTheme.material(preset, mode).colorScheme;
        expect(scheme.brightness, preset.fixedBrightness ?? mode);
        for (final (foreground, background) in [
          (scheme.onSurface, scheme.surface),
          (scheme.onSurfaceVariant, scheme.surfaceContainerLow),
          (scheme.primary, scheme.surface),
          (scheme.onPrimary, scheme.primary),
          (scheme.onPrimaryContainer, scheme.primaryContainer),
        ]) {
          final a = foreground.computeLuminance() + .05;
          final b = background.computeLuminance() + .05;
          expect(
            a > b ? a / b : b / a,
            greaterThanOrEqualTo(4.5),
            reason: '$preset $mode $foreground on $background',
          );
        }
      }
    }
  });

  test('custom palette is saved, activates custom and persists', () async {
    final store = MemoryAppSettingsStore({SettingsController.localeKey: 'en'});
    final settings = SettingsController(store: store);
    final base = CustomThemePalette.fromScheme(
      AppTheme.design(ThemePreset.classic, Brightness.light).colorScheme,
    );
    const newPrimary = Color(0xFF0F7B6C);
    final custom = base
        .withColor(CustomThemeColor.primary, newPrimary)
        .withColor(CustomThemeColor.background, const Color(0xFFF2FBF8));
    await settings.setCustomThemePalette(custom);

    expect(settings.themePreset, ThemePreset.custom);
    expect(settings.customTheme, custom);
    expect(settings.effectiveFixedBrightness, Brightness.light);
    expect(settings.effectiveThemeMode, ThemeMode.light);
    expect(await store.read(SettingsController.paletteKey), 'custom');
    expect(
      CustomThemePalette.decode(
        await store.read(SettingsController.customThemeKey),
      ),
      custom,
    );

    final design = AppTheme.design(
      ThemePreset.custom,
      Brightness.dark,
      custom: custom,
    );
    expect(design.colorScheme.primary, newPrimary);
    expect(design.colorScheme.background, const Color(0xFFF2FBF8));
    expect(design.colorScheme.brightness, Brightness.light);

    final material = AppTheme.material(
      ThemePreset.custom,
      Brightness.dark,
      custom: custom,
    );
    expect(material.colorScheme.primary, newPrimary);
    expect(material.colorScheme.surface, const Color(0xFFF2FBF8));
    expect(material.colorScheme.onError, custom.onDestructive);

    final reloaded = SettingsController(store: store);
    await Future<void>.delayed(Duration.zero);
    expect(reloaded.themePreset, ThemePreset.custom);
    expect(reloaded.customTheme, custom);

    await settings.resetCustomTheme();
    expect(settings.customTheme, isNull);
    expect(settings.themePreset, ThemePreset.classic);
    expect(await store.read(SettingsController.customThemeKey), '');
  });
}
