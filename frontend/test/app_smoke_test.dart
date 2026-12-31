import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/app.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/app/theme/app_tokens.dart';
import 'package:university_messenger/app/theme/chat_background.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/auth_form_widgets.dart';
import 'package:university_messenger/core/widgets/chat_backdrop.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/data/demo_auth_repository.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/chats/presentation/send_transition.dart';
import 'package:university_messenger/features/registration/presentation/professor_profile_screen.dart';
import 'package:university_messenger/features/settings/appearance_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

void main() {
  testWidgets('Peyda is the default and saved fonts take precedence', (
    tester,
  ) async {
    final store = MemoryAppSettingsStore();
    await _openApp(tester, store);
    final welcome = tester.element(find.text('ادامه'));
    expect(Theme.of(welcome).textTheme.bodyMedium?.fontFamily, 'Peyda');
    expect(shadcn.Theme.of(welcome).typography.sans.fontFamily, 'Peyda');

    await tester.pumpWidget(const SizedBox.shrink());
    await store.write(SettingsController.fontKey, 'Vazirmatn');
    await _openApp(tester, store);
    final restored = tester.element(find.text('ادامه'));
    expect(Theme.of(restored).textTheme.bodyMedium?.fontFamily, 'Vazirmatn');
  });

  testWidgets('carousel browses without applying until a card is selected', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final store = MemoryAppSettingsStore({SettingsController.localeKey: 'en'});
    await _openApp(tester, store);
    GoRouter.of(tester.element(find.text('Continue')))
        .go('/settings/appearance');
    await tester.pumpAndSettle();
    final classic = find.text('Basic Blue');
    final start = tester.getCenter(classic);
    await tester.tap(find.byTooltip('Next theme'));
    await tester.pumpAndSettle();
    expect(tester.getCenter(classic).dx, lessThan(start.dx));
    expect(await store.read(SettingsController.paletteKey), isNull);
    await tester.drag(find.text('Basic Purple'), const Offset(180, 0));
    await tester.pumpAndSettle();
    expect(tester.getCenter(classic).dx, closeTo(start.dx, 1));
    await tester.tap(find.text('Basic Purple'));
    await tester.pumpAndSettle();
    expect(await store.read(SettingsController.paletteKey), 'basicPurple');
    await _tapText(tester, 'Change background');
    final stars = find.byKey(const ValueKey('chat-background-stars'));
    await tester.ensureVisible(stars);
    await tester.pumpAndSettle();
    await tester.tap(stars);
    await tester.pumpAndSettle();
    expect(await store.read(SettingsController.chatBackgroundKey), 'stars');
  });

  testWidgets('send choices save and replay the same transition as chat', (
    tester,
  ) async {
    final store = MemoryAppSettingsStore({SettingsController.localeKey: 'en'});
    await _openApp(tester, store);
    GoRouter.of(tester.element(find.text('Continue')))
        .go('/settings/experiments');
    await tester.pumpAndSettle();
    SendTransition preview() =>
        tester.widget<SendTransition>(find.byType(SendTransition));
    final l10n = tester.element(find.byType(SendTransition)).l10n;
    for (final (label, style) in [
      (l10n.sendAnimationFromButton, SendAnimationStyle.fromButton),
      (l10n.sendAnimationFromBar, SendAnimationStyle.fromBar),
      (l10n.sendAnimationFromSide, SendAnimationStyle.fromSide),
      (l10n.sendAnimationPop, SendAnimationStyle.pop),
    ]) {
      await _tapText(tester, label);
      expect(preview().style, style);
      expect(
        SendAnimationStyle.fromStored(
          await store.read(SettingsController.sendAnimationKey),
        ),
        style,
      );
      final replay = find.byTooltip(l10n.replaySendAnimation);
      await tester.ensureVisible(replay);
      await tester.pumpAndSettle();
      await tester.tap(replay);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      expect(preview().animation.value, inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 155));
      expect(preview().animation.isCompleted, isTrue);
    }
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpAndSettle();
    await _tapText(tester, l10n.sendAnimationFromButton);
    expect(preview().animation.isCompleted, isTrue);
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is IconButton &&
                  widget.tooltip == l10n.replaySendAnimation,
            ),
          )
          .onPressed,
      isNull,
    );
    await _tapText(tester, l10n.sendAnimationOff);
    expect(find.byType(Slider), findsNothing);
  });

  testWidgets('text size previews, persists, and resets with system scaling', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.1;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = MemoryAppSettingsStore({SettingsController.localeKey: 'en'});
    Future<void> openAppearance() async {
      await _openApp(tester, store);
      GoRouter.of(tester.element(find.text('Continue')))
          .go('/settings/appearance');
      await tester.pumpAndSettle();
    }

    await openAppearance();
    final screen = find.byType(AppearanceScreen);
    double scaledSize(Finder widget) =>
        MediaQuery.textScalerOf(tester.element(widget)).scale(10);
    final preview = find.text(tester.element(screen).l10n.chatPreviewIncoming);
    final slider = find.byType(Slider);
    await tester.ensureVisible(slider);
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(slider));
    await gesture.moveTo(tester.getTopRight(slider));
    await tester.pumpAndSettle();
    expect(scaledSize(preview), closeTo(14.3, .01));
    expect(scaledSize(screen), closeTo(11, .01));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(await store.read(SettingsController.textSizeKey), '130');
    await tester.pumpWidget(const SizedBox.shrink());
    await openAppearance();
    expect(scaledSize(screen), closeTo(14.3, .01));
    await _tapText(tester, 'Reset');
    expect(scaledSize(screen), closeTo(11, .01));
    expect(await store.read(SettingsController.textSizeKey), '100');
  });

  testWidgets('welcome settings apply and restore language and appearance', (
    tester,
  ) async {
    final store = MemoryAppSettingsStore({SettingsController.localeKey: 'en'});
    await _openApp(tester, store);
    expect(find.text('University Messenger'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await _tapText(tester, 'Language');
    await _tapText(tester, 'Persian');
    await tester.tap(find.text('ظاهر'));
    await tester.pumpAndSettle();
    final screen = find.byType(AppearanceScreen);
    final appearance = tester.element(screen);
    final l10n = appearance.l10n;
    expect(Directionality.of(appearance), TextDirection.rtl);

    expect(find.text(l10n.themeBasicBlue), findsOneWidget);
    expect(find.text(l10n.themeProfessionalBlack), findsOneWidget);
    expect(find.text(l10n.themeBasicRose), findsOneWidget);
    expect(find.text(l10n.themeBasicOrange), findsOneWidget);
    expect(find.text(l10n.themeBasicGreen), findsOneWidget);
    expect(find.text(l10n.themeBasicCyan), findsOneWidget);
    Future<void> select(String label) async {
      final choice = find.text(label);
      await tester.ensureVisible(choice);
      await tester.pumpAndSettle();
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
    expect(Theme.of(appearance).textTheme.bodyMedium?.fontFamily, 'Peyda');
    await select(l10n.fontVazirmatn);
    expect(Theme.of(appearance).textTheme.bodyMedium?.fontFamily, 'Vazirmatn');
    await select(l10n.fontPeyda);
    expect(Theme.of(appearance).textTheme.bodyMedium?.fontFamily, 'Peyda');
    expect(shadcn.Theme.of(appearance).typography.sans.fontFamily, 'Peyda');
    expect(await store.read(SettingsController.fontKey), 'Peyda');
    expect(preview, findsNothing);
    await select(l10n.themeBasicOrange);
    await select(l10n.changeChatBackground);
    final dots = find.byKey(const ValueKey('chat-background-dots'));
    await tester.ensureVisible(dots);
    await tester.pumpAndSettle();
    await tester.tap(dots);
    await tester.pumpAndSettle();
    expect(preview, findsOneWidget);
    final ripples = find.byKey(const ValueKey('chat-background-ripples'));
    await tester.ensureVisible(ripples);
    await tester.pumpAndSettle();
    await tester.tap(ripples);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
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
    await _openApp(tester, store);
    final title = tester.element(find.text('پیام‌رسان دانشگاه'));
    expect(Directionality.of(title), TextDirection.rtl);
    expect(Theme.of(title).textTheme.bodyMedium?.fontFamily, 'Peyda');
    expect(Theme.of(title).brightness, Brightness.dark);
    expect(shadcn.Theme.of(title).brightness, Brightness.dark);
    expect(
      Theme.of(title).extension<AppTokens>()?.preset,
      ThemePreset.basicOrange,
    );
    await tester.tap(find.byTooltip(title.l10n.settings));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.appearance));
    await tester.pumpAndSettle();
    expect(preview, findsOneWidget);
    await select(l10n.fontVazirmatn);
    expect(await store.read(SettingsController.fontKey), 'Vazirmatn');
  });

  testWidgets('signs in with localized phone and OTP digits', (tester) async {
    final store = MemoryAppSettingsStore();
    await _openApp(tester, store);
    final router = GoRouter.of(tester.element(find.text('ادامه')));
    expect(router.state.uri.path, '/phone');
    expect(find.byType(EditableText), findsNothing);
    await _tapText(tester, 'ادامه');
    for (var step = 0; step < 3; step++) {
      await tester.tap(find.byTooltip('بعدی'));
      await tester.pumpAndSettle();
    }
    await _tapText(tester, 'ادامه با شماره همراه');
    expect(router.state.uri.path, '/phone');
    expect(await store.read(SettingsController.introductionSeenKey), 'true');

    final field = find.byType(EditableText);
    expect(tester.widget<EditableText>(field).textDirection, TextDirection.ltr);
    await tester.tap(find.text('دریافت کد تأیید'));
    await tester.pumpAndSettle();
    expect(find.text('یک شماره همراه معتبر ایرانی وارد کنید.'), findsOneWidget);

    await tester.enterText(field, '+۹۸ ۹۱۲ ۱۲۳ ۴۵۹۹');
    expect(tester.widget<EditableText>(field).controller.text, '۹۱۲۱۲۳۴۵۹۹');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('تأیید شماره تلفن'), findsOneWidget);
    expect(
      find.textContaining('+98\u00a0•••\u00a0•••\u00a04599'),
      findsOneWidget,
    );
    expect(find.textContaining('+989121234599'), findsNothing);
    final otp = tester.widget<EditableText>(find.byType(EditableText));
    // EditableText.textDirection is nullable on current SDKs; the field
    // inherits LTR from its Directionality ancestor.
    expect(
      Directionality.of(tester.element(find.byType(EditableText))),
      TextDirection.ltr,
    );
    expect(otp.autofillHints, contains(AutofillHints.oneTimeCode));

    await _tapText(tester, 'تأیید و ادامه');
    expect(find.text('کد شش‌رقمی کامل را وارد کنید.'), findsOneWidget);
    await tester.enterText(field, '۰۰۰۰۰۰');
    await _tapText(tester, 'تأیید و ادامه', waitForRequest: true);
    expect(find.text('این کد درست نیست.'), findsOneWidget);
    expect(find.text('ارسال دوباره کد'), findsNothing);
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    await _tapText(tester, 'ارسال دوباره کد', waitForRequest: true);
    expect(find.text('این کد درست نیست.'), findsNothing);
    expect(find.text('ارسال دوباره کد'), findsNothing);

    await tester.enterText(field, '۱۲٣۴۵۶');
    await _tapText(tester, 'تأیید و ادامه', waitForRequest: true);
    expect(find.byType(ProfessorProfileScreen), findsOneWidget);
  });

  testWidgets(
    'student can review, edit, submit, restore and leave pending approval',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      final settings = MemoryAppSettingsStore();
      final repository = DemoAuthRepository();
      final tokens = MemoryTokenStore();
      await _openApp(tester, settings, repository: repository, tokens: tokens);
      await _tapText(tester, 'ادامه');
      await _tapText(tester, 'رد کردن معرفی');
      await _tapText(tester, 'ادامه با شماره همراه');

      final input = find.byType(EditableText);
      await tester.enterText(input, '۰۹۱۲۱۲۳۴۵۶۷');
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      await tester.ensureVisible(input);
      expect(input.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.textContaining('123456'), findsOneWidget);
      await tester.enterText(input, '۱۲۳۴۵۶');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      tester.view.resetViewInsets();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(find.text('ثبت‌نام دانشجویی'), findsOneWidget);
      Finder field(String label) => find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is AuthTextField && widget.label == label,
        ),
        matching: find.byType(EditableText),
      );
      expect(
        tester.getTopLeft(field('نام')).dy,
        lessThan(tester.getTopLeft(field('نام خانوادگی')).dy),
      );
      expect(
        tester.widget<EditableText>(field('کد ملی')).textDirection,
        TextDirection.ltr,
      );
      expect(
        tester.widget<EditableText>(field('شماره دانشجویی')).textDirection,
        TextDirection.ltr,
      );
      await _tapText(tester, 'ادامه');
      expect(find.text('تکمیل این بخش الزامی است.'), findsWidgets);

      final details = {
        'نام': 'سارا',
        'نام خانوادگی': 'احمدی',
        'کد ملی': '۰۰۸۴۵۷۵۹۴۹',
        'دانشکده یا گروه':
            'دانشکده مهندسی برق و کامپیوتر، گروه مهندسی کامپیوتر',
        'شماره دانشجویی': '40310001-A',
      };
      for (final entry in details.entries) {
        await tester.ensureVisible(field(entry.key));
        await tester.enterText(field(entry.key), entry.value);
      }

      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(field('نام')).dy,
        tester.getTopLeft(field('نام خانوادگی')).dy,
      );
      final heading = find.text('ثبت‌نام دانشجویی');
      expect(tester.getCenter(heading).dx, closeTo(720, 1));
      expect(Directionality.of(tester.element(heading)), TextDirection.rtl);
      await _tapText(tester, 'کارشناسی');
      await _tapText(tester, 'کارشناسی ارشد');
      await _tapText(tester, 'ادامه');
      expect(find.text('••••••5949'), findsOneWidget);
      expect(find.text('0084575949'), findsNothing);
      expect(find.text('کارشناسی ارشد'), findsOneWidget);

      tester.view.physicalSize = const Size(768, 790);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(find.text(details['دانشکده یا گروه']!), findsOneWidget);
      expect(find.text('40310001-A'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _tapText(tester, 'بازگشت و ویرایش');
      expect(tester.widget<EditableText>(field('نام')).controller.text, 'سارا');
      await _tapText(tester, 'ادامه');
      await _tapText(tester, 'ثبت و ارسال اطلاعات', waitForRequest: true);
      expect(find.text('در انتظار تأیید'), findsOneWidget);
      expect(tokens.value, isNotNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await _openApp(tester, settings, repository: repository, tokens: tokens);
      expect(find.text('درخواست شما ثبت شد'), findsOneWidget);
      await _tapText(tester, 'خروج از حساب', waitForRequest: true);
      expect(find.text('ورود به تله‌پیام'), findsOneWidget);
      expect(tokens.value, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('renders only the account status and correction note it has', (
    tester,
  ) async {
    final settings = MemoryAppSettingsStore();
    final tokens = MemoryTokenStore()
      ..value = const StoredTokens(
        accessToken: 'access',
        refreshToken: 'refresh',
      );
    final repository = _RestoredAccountRepository();
    await _openApp(tester, settings, repository: repository, tokens: tokens);
    expect(find.text('نیاز به اصلاح اطلاعات'), findsOneWidget);
    expect(find.text('یادداشت مدیر دانشگاه'), findsNothing);
    await _tapText(tester, 'اصلاح اطلاعات');
    expect(find.text('ثبت‌نام دانشجویی'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    const note = 'شماره دانشجویی را با پروندهٔ دانشگاه تطبیق دهید.';
    repository.account = repository.account.copyWith(
      status: AccountStatus.pendingProfile,
      correctionNote: note,
    );
    await _openApp(tester, settings, repository: repository, tokens: tokens);
    expect(find.text('اصلاح اطلاعات درخواست شده است'), findsOneWidget);
    expect(find.text(note), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    repository.account = repository.account.copyWith(
      status: AccountStatus.suspended,
    );
    await _openApp(tester, settings, repository: repository, tokens: tokens);
    expect(find.text('حساب کاربری مسدود شده است'), findsOneWidget);
    await _tapText(tester, 'خروج از حساب', waitForRequest: true);
    expect(find.text('ورود به تله‌پیام'), findsOneWidget);
    expect(tokens.value, isNull);
  });
}

Future<void> _openApp(
  WidgetTester tester,
  AppSettingsStore store, {
  DemoAuthRepository? repository,
  MemoryTokenStore? tokens,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsControllerProvider.overrideWith(
          (_) => SettingsController(store: store),
        ),
        authRepositoryProvider.overrideWithValue(
          repository ?? DemoAuthRepository(),
        ),
        tokenStoreProvider.overrideWithValue(tokens ?? MemoryTokenStore()),
        accountCacheProvider.overrideWithValue(MemoryAccountCache()),
      ],
      child: const UniversityMessengerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapText(
  WidgetTester tester,
  String label, {
  bool waitForRequest = false,
}) async {
  final text = find.text(label);
  await tester.ensureVisible(text);
  await tester.pumpAndSettle();
  await tester.tap(text);
  if (waitForRequest) await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
}

class _RestoredAccountRepository extends DemoAuthRepository {
  Account account = Account(
    id: 'student',
    phone: '+989121234567',
    role: UserRole.student,
    status: AccountStatus.rejected,
    createdAt: DateTime.utc(2026),
  );

  @override
  Future<Account> getMe(String accessToken) async => account;
}
