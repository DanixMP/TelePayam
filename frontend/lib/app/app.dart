import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/app_locale.dart'
    if (dart.library.js_interop) 'package:university_messenger/app/app_locale_web.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/router.dart';
import 'package:university_messenger/app/theme/app_theme.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class UniversityMessengerApp extends ConsumerWidget {
  const UniversityMessengerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final preset = settings.themePreset;
    final themeMode = settings.effectiveThemeMode;
    final primaryOverride = settings.uiPrimaryColor;
    final accentOverride = settings.uiAccentColor;
    final router = ref.watch(routerProvider);

    ThemeData materialTheme(Brightness brightness) {
      final theme = AppTheme.material(preset, brightness);
      if (primaryOverride == null && accentOverride == null) return theme;
      final scheme = theme.colorScheme;
      return theme.copyWith(
        colorScheme: scheme.copyWith(
          primary: primaryOverride ?? scheme.primary,
          secondary: accentOverride ?? scheme.secondary,
        ),
      );
    }

    shadcn.ThemeData designTheme(Brightness brightness) {
      final theme = AppTheme.design(preset, brightness);
      if (primaryOverride == null && accentOverride == null) return theme;
      final scheme = theme.colorScheme;
      return theme.copyWith(
        colorScheme: () => scheme.copyWith(
          primary: () => primaryOverride ?? scheme.primary,
          secondary: () => accentOverride ?? scheme.secondary,
        ),
      );
    }

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.l10n.appTitle,
      routerConfig: router,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        shadcn.ShadcnLocalizations.delegate,
      ],
      theme: materialTheme(Brightness.light),
      darkTheme: materialTheme(Brightness.dark),
      themeMode: themeMode,
      builder: (context, child) => shadcn.ShadcnLayer(
        theme: designTheme(Brightness.light),
        darkTheme: designTheme(Brightness.dark),
        scaling: const shadcn.AdaptiveScaling(),
        themeMode: switch (themeMode) {
          ThemeMode.system => shadcn.ThemeMode.system,
          ThemeMode.light => shadcn.ThemeMode.light,
          ThemeMode.dark => shadcn.ThemeMode.dark,
        },
        child: child,
        builder: (context, child) {
          updateAppLocale(context.l10n, Directionality.of(context));
          return child ?? const SizedBox.shrink();
        },
      ),
    );
  }
}
