import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/app.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/data/demo_auth_repository.dart';
import 'package:university_messenger/features/registration/presentation/professor_profile_screen.dart';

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
    expect(find.text('ظاهر'), findsOneWidget);
    await tester.tap(find.text('تیره'));
    await tester.pumpAndSettle();
    final appearance = tester.element(find.text('ظاهر'));
    expect(Directionality.of(appearance), TextDirection.rtl);
    expect(Theme.of(appearance).brightness, Brightness.dark);
    expect(shadcn.Theme.of(appearance).brightness, Brightness.dark);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('پیام‌رسان دانشگاه'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await _openWelcome(tester, store);
    final title = tester.element(find.text('پیام‌رسان دانشگاه'));
    expect(Directionality.of(title), TextDirection.rtl);
    expect(Theme.of(title).brightness, Brightness.dark);
    expect(shadcn.Theme.of(title).brightness, Brightness.dark);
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
