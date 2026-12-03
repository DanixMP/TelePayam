import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/app_locale.dart'
    if (dart.library.js_interop) 'package:university_messenger/app/app_locale_web.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/router.dart';
import 'package:university_messenger/app/theme/app_theme.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/calls/calls_feature.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class UniversityMessengerApp extends ConsumerWidget {
  const UniversityMessengerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final preset = settings.themePreset;
    final themeMode = settings.effectiveThemeMode;
    final router = ref.watch(routerProvider);
    final active =
        ref.watch(authControllerProvider).state.account?.status ==
        AccountStatus.active;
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
      theme: AppTheme.material(preset, Brightness.light),
      darkTheme: AppTheme.material(preset, Brightness.dark),
      themeMode: themeMode,
      builder: (context, child) => shadcn.ShadcnLayer(
        theme: AppTheme.design(preset, Brightness.light),
        darkTheme: AppTheme.design(preset, Brightness.dark),
        scaling: const shadcn.AdaptiveScaling(),
        themeMode: switch (themeMode) {
          ThemeMode.system => shadcn.ThemeMode.system,
          ThemeMode.light => shadcn.ThemeMode.light,
          ThemeMode.dark => shadcn.ThemeMode.dark,
        },
        child: child,
        builder: (context, child) {
          final l10n = context.l10n;
          updateAppLocale(l10n, Directionality.of(context));
          if (!active || child == null) return child ?? const SizedBox.shrink();
          final calls = ref.watch(callControllerProvider).state;
          final call = calls.currentCall ?? calls.incomingCall;
          if (call == null ||
              (call.status != CallStatus.ringing &&
                  call.status != CallStatus.active)) {
            return child;
          }
          final incoming =
              calls.incomingCall?.id == call.id &&
              calls.currentCall?.id != call.id;
          return Stack(
            children: [
              Positioned.fill(child: child),
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  minimum: const EdgeInsets.all(12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: shadcn.Card(
                      padding: const EdgeInsets.all(12),
                      child: AppItemRow(
                        leading: Icon(
                          call.kind == CallKind.video
                              ? Icons.videocam_rounded
                              : Icons.call_rounded,
                        ),
                        title: Text(
                          incoming ? l10n.callIncoming : l10n.callActive,
                        ),
                        subtitle: Text(
                          call.status == CallStatus.active
                              ? l10n.callConnected
                              : l10n.callRinging,
                        ),
                        trailing: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: shadcn.SecondaryButton(
                            onPressed: () => incoming
                                ? router.push(
                                    CallRoutes.incomingLocation(
                                      callId: call.id,
                                    ),
                                  )
                                : router.push(CallRoutes.active),
                            child: Text(
                              incoming ? l10n.callAnswer : l10n.callReturn,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
