import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/app_locale.dart'
    if (dart.library.js_interop) 'package:university_messenger/app/app_locale_web.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/router.dart';
import 'package:university_messenger/app/theme/app_text_scaler.dart';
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
    final customTheme = settings.customTheme;
    final router = ref.watch(routerProvider);

    ThemeData materialTheme(Brightness brightness) => AppTheme.material(
      preset,
      brightness,
      custom: customTheme,
      font: settings.font,
    );

    shadcn.ThemeData designTheme(Brightness brightness) => AppTheme.design(
      preset,
      brightness,
      custom: customTheme,
      font: settings.font,
    );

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
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              textScaler: AppTextScaler(
                media.textScaler,
                settings.textSizePercent / 100,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
