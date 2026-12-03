import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/app.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/app/theme/app_tokens.dart';
import 'package:university_messenger/app/theme/chat_background.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/chat_backdrop.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/data/demo_auth_repository.dart';
import 'package:university_messenger/features/registration/presentation/professor_profile_screen.dart';
import 'package:university_messenger/features/settings/appearance_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

void main() {
  testWidgets('welcome settings apply and restore language and appearance', (
    tester,
  ) async {
    final store = MemoryAppSettingsStore({SettingsController.localeKey: 'en'});
    await _openWelcome(tester, store);
    expect(find.text('University Messenger'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Persian'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ظاهر'));
    await tester.pumpAndSettle();
    final screen = find.byType(AppearanceScreen);
    final appearance = tester.element(screen);
    final l10n = appearance.l10n;
    expect(Directionality.of(appearance), TextDirection.rtl);

    expect(find.text(l10n.themeClassic), findsOneWidget);
    expect(find.text(l10n.themeOledDark), findsOneWidget);
    expect(find.text(l10n.themeCrimsonRose), findsOneWidget);
    expect(find.text(l10n.themeAutumn), findsOneWidget);
    expect(find.text(l10n.themeSpring), findsOneWidget);
    expect(find.text(l10n.themeSummer), findsOneWidget);
    expect(find.text(l10n.backgroundPlain), findsOneWidget);
    expect(find.text(l10n.backgroundDots), findsOneWidget);
    expect(find.text(l10n.backgroundRipples), findsOneWidget);
    Future<void> select(String label) async {
      final choice = find.text(label);
      await tester.ensureVisible(choice);
      await tester.tap(choice);
      await tester.pumpAndSettle();
    }

    final preview = find.descendant(
      of: find.ancestor(
        of: find.text(l10n.chatPreviewIncoming),
        matching: find.byType(ChatBackdrop),
      ),
      matching: find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter != null,
      ),
    );
    expect(preview, findsNothing);
    await select(l10n.themeAutumn);
    await select(l10n.backgroundDots);
    expect(preview, findsOneWidget);
    await select(l10n.backgroundRipples);
    await select(l10n.darkTheme);
    expect(Theme.of(appearance).brightness, Brightness.dark);
    expect(shadcn.Theme.of(appearance).brightness, Brightness.dark);
    expect(
      await store.read(SettingsController.chatBackgroundKey),
      ChatBackground.ripples.name,
    );
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(find.text('پیام‌رسان دانشگاه'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await _openWelcome(tester, store);
    final title = tester.element(find.text('پیام‌رسان دانشگاه'));
    expect(Directionality.of(title), TextDirection.rtl);
    expect(Theme.of(title).brightness, Brightness.dark);
    expect(shadcn.Theme.of(title).brightness, Brightness.dark);
    expect(Theme.of(title).extension<AppTokens>()?.preset, ThemePreset.autumn);
    await tester.tap(find.byTooltip(title.l10n.settings));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.appearance));
    await tester.pumpAndSettle();
    expect(preview, findsOneWidget);
  });

  testWidgets('signs in with localized phone and OTP digits', (tester) async {
    await _openWelcome(tester, MemoryAppSettingsStore());
    await tester.tap(find.text('ادامه'));
    await tester.pumpAndSettle();

    final field = find.byType(shadcn.TextField);
    expect(Directionality.of(tester.element(field)), TextDirection.ltr);
    await tester.tap(find.text('ارسال کد'));
    await tester.pumpAndSettle();
    expect(find.text('یک شماره همراه معتبر ایرانی وارد کنید.'), findsOneWidget);

    await tester.enterText(field, '۰۹۱۲۱۲۳۴۵۹۹');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('پیامک‌های خود را بررسی کنید'), findsOneWidget);
    final otp = tester.widget<EditableText>(find.byType(EditableText));
    expect(otp.textDirection, TextDirection.ltr);
    expect(otp.autofillHints, contains(AutofillHints.oneTimeCode));

    await tester.enterText(field, '۱۲٣۴۵۶');
    await tester.tap(find.byType(shadcn.PrimaryButton));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.byType(ProfessorProfileScreen), findsOneWidget);
  });
}

Future<void> _openWelcome(WidgetTester tester, AppSettingsStore store) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsControllerProvider.overrideWith(
          (_) => SettingsController(store: store),
        ),
        authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
        tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
        accountCacheProvider.overrideWithValue(MemoryAccountCache()),
      ],
      child: const UniversityMessengerApp(),
    ),
  );
  await tester.pumpAndSettle();
}
