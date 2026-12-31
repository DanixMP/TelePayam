import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/app.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/router.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/app/theme/chat_background.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';
import 'package:university_messenger/core/network/api_client.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_switch_row.dart';
import 'package:university_messenger/core/widgets/app_tabs.dart';
import 'package:university_messenger/core/widgets/messenger_mark.dart';
import 'package:university_messenger/core/widgets/radial_action_button.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/calls/calls_feature.dart';
import 'package:university_messenger/features/chats/presentation/chat_list_pane.dart';
import 'package:university_messenger/features/people/directory_screen.dart';
import 'package:university_messenger/features/reports/reports.dart';
import 'package:university_messenger/features/services/presentation/services_home_screen.dart';
import 'package:university_messenger/features/services/services_routes.dart';
import 'package:university_messenger/features/settings/settings_screen.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

import 'support/active_account_repository.dart';

void main() {
  testWidgets('voice call controls stay accessible and hang up is retryable', (
    tester,
  ) async {
    _setViewport(tester, const Size(320, 640));
    final media = _TestCallMediaAdapter();
    final endResponse = Completer<void>();
    var endRequests = 0;
    const call = {
      'id': 'call-1',
      'conversation_id': 'chat-1',
      'caller_id': ActiveAccountRepository.accountId,
      'kind': 'audio',
      'status': 'active',
      'started_at': '2025-01-02T10:00:00Z',
    };
    final settings = await _openApp(
      tester,
      UserRole.student,
      media: media,
      handleRequest: (request, handler) {
        if (request.path == '/calls/call-1/end' && ++endRequests == 1) {
          unawaited(
            endResponse.future.then((_) {
              handler.reject(DioException(requestOptions: request));
            }),
          );
          return true;
        }
        final data = switch (request.path) {
          '/calls' => [call],
          '/calls/token' => {'url': 'ws://example.test', 'token': 'token'},
          '/calls/call-1/end' => {...call, 'status': 'ended'},
          _ => null,
        };
        if (data == null) return false;
        handler.resolve(Response(requestOptions: request, data: data));
        return true;
      },
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(UniversityMessengerApp)),
    );
    final controller = container.read(callControllerProvider);
    unawaited(controller.refreshHistory());
    await tester.pumpAndSettle();

    final returnToCall = find.text('Return to call');
    await tester.tap(returnToCall);
    await tester.pumpAndSettle();
    expect(returnToCall, findsNothing);
    expect(find.text('End call').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('Mute microphone'));
    await tester.pumpAndSettle();
    expect(media.microphoneEnabled, isFalse);
    await tester.tap(find.byTooltip('Unmute microphone'));
    await tester.pumpAndSettle();
    expect(media.microphoneEnabled, isTrue);
    await tester.tap(find.byTooltip('Use speaker'));
    await tester.pumpAndSettle();
    expect(media.speakerEnabled, isTrue);
    await tester.tap(find.byTooltip('Use earpiece'));
    await tester.pumpAndSettle();
    expect(media.speakerEnabled, isFalse);
    await tester.tap(find.byTooltip('Turn camera on'));
    await tester.pumpAndSettle();
    expect(media.cameraEnabled, isTrue);
    expect(find.text('Waiting for video'), findsOneWidget);
    expect(controller.state.currentCall?.id, 'call-1');
    media.setRemoteVideo(true);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Turn camera off'));
    await tester.pumpAndSettle();
    expect(media.cameraEnabled, isFalse);
    expect(find.text('Remote video'), findsOneWidget);
    media.setRemoteVideo(false);
    await tester.pumpAndSettle();
    expect(find.text('Remote video'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(returnToCall.hitTestable(), findsOneWidget);
    expect(media.connection, CallMediaConnection.connected);

    container.read(routerProvider).go(CallRoutes.active);
    await tester.pumpAndSettle();
    expect(find.byType(ActiveCallScreen), findsOneWidget);
    expect(returnToCall, findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(returnToCall.hitTestable(), findsOneWidget);

    await tester.tap(returnToCall);
    await tester.pumpAndSettle();

    final change = settings.setLocale(const Locale('fa'));
    await tester.pumpAndSettle();
    await change;
    final l10n = tester.element(find.byType(ActiveCallScreen)).l10n;
    final endCall = find.text(l10n.callEndCall);
    await tester.tap(endCall);
    await tester.pumpAndSettle();
    expect(media.connection, CallMediaConnection.disconnected);
    expect(find.text(l10n.callEnding), findsWidgets);

    endResponse.complete();
    await tester.pumpAndSettle();
    expect(find.text(l10n.callEndFailed), findsOneWidget);
    expect(endCall.hitTestable(), findsOneWidget);
    await tester.tap(endCall);
    await tester.pumpAndSettle();
    expect(endRequests, 2);
    expect(find.byType(ActiveCallScreen), findsNothing);
    expect(find.byType(ChatListPane), findsOneWidget);
    expect(find.text(l10n.callReturn), findsNothing);
  });

  testWidgets('Contacts accepts Persian phone digits and preserves ID search', (
    tester,
  ) async {
    _setViewport(tester, const Size(320, 640));
    RequestOptions? request;
    final settings = await _openApp(
      tester,
      UserRole.student,
      handleRequest: (options, handler) {
        if (options.path != '/search' && options.path != '/search/phone') {
          return false;
        }
        request = options;
        handler.resolve(
          Response(
            requestOptions: options,
            data: options.path == '/search'
                ? <dynamic>[]
                : {
                    'id': 'contact',
                    'kind': 'user',
                    'title': 'Sara',
                    'handle': 'sara',
                  },
          ),
        );
        return true;
      },
    );
    await tester.tap(find.byTooltip('Contacts'));
    await tester.pumpAndSettle();
    final search = find.widgetWithText(shadcn.PrimaryButton, 'Search');
    await tester.enterText(find.byType(EditableText), '@sara');
    await tester.tap(search);
    await tester.pumpAndSettle();
    expect(request?.queryParameters, {'q': 'sara'});

    final change = settings.setLocale(const Locale('fa'));
    await tester.pumpAndSettle();
    await change;
    final directory = tester.element(find.byType(DirectoryScreen));
    final l10n = directory.l10n;
    expect(Directionality.of(directory), TextDirection.rtl);
    await tester.tap(find.text(l10n.findByPhone));
    await tester.pumpAndSettle();
    final field = find.byType(EditableText);
    expect(tester.widget<EditableText>(field).textDirection, TextDirection.ltr);
    await tester.enterText(field, '۰۹۱۲ ۱۲۳ ۴۵۶۷');
    await tester.tap(
      find.widgetWithText(shadcn.PrimaryButton, l10n.directorySearch),
    );
    await tester.pumpAndSettle();
    expect(request?.path, '/search/phone');
    expect(request?.method, 'POST');
    expect(request?.data, {'phone': '+989121234567'});
    expect(request?.queryParameters, isEmpty);
    expect(find.widgetWithText(AppActionRow, 'Sara'), findsOneWidget);
  });

  testWidgets('compact selection travels and hover animates in both locales', (
    tester,
  ) async {
    _setViewport(tester, const Size(320, 780));
    final settings = await _openApp(tester, UserRole.student);
    final frostedNavbar = find.byType(BackdropFilter);
    final indicator = find.byKey(const ValueKey('navigation-indicator'));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    for (final locale in const [Locale('en'), Locale('fa')]) {
      final changing = settings.setLocale(locale);
      await tester.pumpAndSettle();
      await changing;
      final l10n = tester.element(frostedNavbar).l10n;
      final chats = find.byTooltip(l10n.chats);
      final settingsTab = find.byTooltip(l10n.settings);
      final icon = find.descendant(
        of: settingsTab,
        matching: find.byType(ScaleTransition),
      );
      final from = tester.getCenter(indicator).dx;
      final to = tester.getCenter(settingsTab).dx;
      expect(from, closeTo(tester.getCenter(chats).dx, 0.1));
      expect(to - from, locale.languageCode == 'en' ? isPositive : isNegative);

      await mouse.moveTo(tester.getCenter(settingsTab));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 45));
      expect(
        tester.widget<ScaleTransition>(icon).scale.value,
        inExclusiveRange(1.0, 1.12),
      );
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(tester.widget<ScaleTransition>(icon).scale.value, 1);

      await tester.tap(settingsTab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 65));
      final progress = (tester.getCenter(indicator).dx - from) / (to - from);
      expect(progress, inExclusiveRange(0.0, 1.0));
      await tester.pumpAndSettle();
      expect(tester.getCenter(indicator).dx, closeTo(to, 0.1));
      await tester.tap(chats);
      await tester.pumpAndSettle();
    }
    await mouse.removePointer();
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    final settingsTab = find.byTooltip(
      tester.element(frostedNavbar).l10n.settings,
    );
    final destination = tester.getCenter(settingsTab).dx;
    await tester.tap(settingsTab);
    await tester.pump();
    expect(tester.getCenter(indicator).dx, closeTo(destination, 0.1));
  });

  testWidgets(
    'services are a student destination on compact and wide screens',
    (tester) async {
      const width = 320.0;
      _setViewport(tester, const Size(width, 780));
      final settings = await _openApp(tester, UserRole.student);
      final chats = find.byTooltip('Chats');
      final services = find.byTooltip('University services');
      expect(tester.getSize(services).width, greaterThanOrEqualTo(48));

      await _openNavigationPanel(tester);
      expect(services.hitTestable(), findsNothing);
      expect(
        find.widgetWithText(AppActionRow, 'University services').hitTestable(),
        findsOneWidget,
      );
      expect(find.text('My reports'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(services);
      await tester.pumpAndSettle();
      expect(find.byType(ServicesHomeScreen), findsOneWidget);
      final requestTab = find.descendant(
        of: find.byType(AppTabs),
        matching: find.text('My requests'),
      );
      await tester.tap(requestTab);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transcript'));
      await tester.pumpAndSettle();
      expect(find.text('Request details'), findsOneWidget);
      expect(chats, findsNothing);

      final ticketChat = find.text('Request chat');
      await tester.ensureVisible(ticketChat);
      await tester.tap(ticketChat);
      await tester.pumpAndSettle();
      expect(chats, findsNothing);
      final incoming = find.text('درخواست شما بررسی شد.');
      final outgoing = find.text('Thank you.');
      for (final language in ['en', 'fa']) {
        final change = settings.setLocale(Locale(language));
        await tester.pumpAndSettle();
        await change;
        expect(tester.getCenter(incoming).dx, lessThan(width / 2));
        expect(tester.getCenter(outgoing).dx, greaterThan(width / 2));
        expect(Directionality.of(tester.element(incoming)), TextDirection.rtl);
        expect(Directionality.of(tester.element(outgoing)), TextDirection.ltr);
      }
      final toEnglish = settings.setLocale(const Locale('en'));
      await tester.pumpAndSettle();
      await toEnglish;
      await tester.tap(find.byType(AppBackButton));
      await tester.pumpAndSettle();
      expect(find.text('Request details'), findsOneWidget);
      expect(chats, findsNothing);
      await tester.tap(find.byType(AppBackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ServicesHomeScreen), findsOneWidget);
      expect(find.text('Transcript'), findsOneWidget);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('My reports'), findsOneWidget);
      expect(find.text('Moderation queue'), findsNothing);
      await tester.tap(chats);
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(1280, 720);
      await tester.pumpAndSettle();
      expect(chats, findsNothing);
      for (final language in ['en', 'fa']) {
        final changing = settings.setLocale(Locale(language));
        await tester.pumpAndSettle();
        await changing;
        final inbox = find.byType(ChatListPane);
        final l10n = tester.element(inbox).l10n;
        final entry = find.byTooltip(l10n.universityServices);
        final title = find.text(l10n.chats);
        final paneCenter = tester.getCenter(inbox).dx;
        expect(tester.getCenter(title).dx, closeTo(paneCenter, 0.1));
        expect(
          tester.getCenter(entry).dx - paneCenter,
          language == 'en' ? isPositive : isNegative,
        );
        await tester.tap(entry);
        await tester.pumpAndSettle();
        expect(find.byType(shadcn.NavigationRail), findsOneWidget);
        await tester.tap(find.byType(AppBackButton));
        await tester.pumpAndSettle();
        expect(entry, findsOneWidget);
        expect(title, findsOneWidget);
      }
      ProviderScope.containerOf(
        tester.element(find.byType(UniversityMessengerApp)),
      ).read(routerProvider).go(ModeratorQueueScreen.path);
      await tester.pumpAndSettle();
      expect(find.byType(ModeratorQueueScreen), findsNothing);
      expect(find.byType(ChatListPane), findsOneWidget);
    },
  );

  testWidgets('staff can open their queue from University services', (
    tester,
  ) async {
    _setViewport(tester, const Size(320, 780));
    final settings = await _openApp(tester, UserRole.staff);
    expect(find.byTooltip('Contacts'), findsNothing);
    await tester.tap(find.byTooltip('University services'));
    await tester.pumpAndSettle();
    expect(find.text('Staff queue'), findsOneWidget);
    expect(find.byType(ServicesHomeScreen), findsOneWidget);
    expect(
      find
          .widgetWithText(shadcn.SecondaryButton, 'Claim request')
          .hitTestable(),
      findsOneWidget,
    );

    final toPersian = settings.setLocale(const Locale('fa'));
    await tester.pumpAndSettle();
    await toPersian;
    expect(
      find.widgetWithText(shadcn.SecondaryButton, 'قبول درخواست').hitTestable(),
      findsOneWidget,
    );
    final persian = lookupAppLocalizations(const Locale('fa'));
    await tester.tap(find.byTooltip(persian.chats));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1280, 720);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(persian.universityServices));
    await tester.pumpAndSettle();
    expect(find.text(persian.serviceStaffQueue), findsOneWidget);
  });

  testWidgets('navigation theme persists and Settings owns report navigation', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 780));
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final store = MemoryAppSettingsStore({SettingsController.localeKey: 'en'});
    await _openApp(tester, UserRole.moderator, store: store);
    final chats = find.byTooltip('Chats');
    final toggle = find.widgetWithText(AppSwitchRow, 'Dark mode');
    final menuSettings = find.widgetWithText(AppActionRow, 'Settings');
    ProviderScope.containerOf(
      tester.element(find.byType(UniversityMessengerApp)),
    ).read(routerProvider).go(ServiceRoutes.root);
    await tester.pumpAndSettle();
    expect(find.byTooltip('University services'), findsNothing);
    expect(find.byType(ChatListPane), findsOneWidget);
    await _openNavigationPanel(tester);
    expect(tester.widget<AppSwitchRow>(toggle).value, isFalse);
    expect(find.text('Moderation queue'), findsNothing);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(toggle)).brightness, Brightness.dark);
    expect(chats.hitTestable(), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await _openApp(tester, UserRole.moderator, store: store);
    await _openNavigationPanel(tester);
    expect(tester.widget<AppSwitchRow>(toggle).value, isTrue);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(await store.read(SettingsController.themeKey), ThemeMode.light.name);
    expect(Theme.of(tester.element(toggle)).brightness, Brightness.light);

    await tester.tap(menuSettings);
    await tester.pumpAndSettle();
    expect(chats, findsNothing);
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    final professionalBlack = find.text('Professional Black');
    await tester.ensureVisible(professionalBlack);
    await tester.tap(professionalBlack);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(professionalBlack)).brightness,
      Brightness.light,
    );
    expect(await store.read(SettingsController.themeKey), ThemeMode.light.name);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    await _openNavigationPanel(tester);
    final enabledToggle = tester.widget<AppSwitchRow>(toggle);
    expect(enabledToggle.value, isFalse);
    expect(enabledToggle.onChanged, isNotNull);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(toggle)).brightness, Brightness.dark);

    await tester.tap(menuSettings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    final basicBlue = find.text('Basic Blue');
    await tester.ensureVisible(basicBlue);
    await tester.tap(basicBlue);
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(basicBlue)).brightness, Brightness.dark);

    final light = find.widgetWithText(AppActionRow, 'Light');
    await tester.ensureVisible(light);
    await tester.pumpAndSettle();
    await tester.tap(light);
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(light)).brightness, Brightness.light);

    final professionalBlackAgain = find.text('Professional Black');
    await tester.ensureVisible(professionalBlackAgain);
    await tester.pumpAndSettle();
    await tester.tap(professionalBlackAgain);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(professionalBlackAgain)).brightness,
      Brightness.light,
    );
    final dark = find.widgetWithText(AppActionRow, 'Dark');
    await tester.ensureVisible(dark);
    await tester.pumpAndSettle();
    expect(tester.widget<AppActionRow>(dark).onPressed, isNotNull);
    await tester.tap(dark);
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(dark)).brightness, Brightness.dark);
    final professionalSettings = SettingsController(store: store);
    addTearDown(professionalSettings.dispose);
    await tester.pump();
    expect(professionalSettings.themePreset, ThemePreset.professionalBlack);
    expect(professionalSettings.themeMode, ThemeMode.dark);
    expect(professionalSettings.effectiveThemeMode, ThemeMode.dark);

    final grayTones = find.text('Basic Gray');
    await tester.ensureVisible(grayTones);
    await tester.pumpAndSettle();
    await tester.tap(grayTones);
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(grayTones)).brightness, Brightness.dark);
    final changeBackground = find.text('Change background');
    await tester.ensureVisible(changeBackground);
    await tester.pumpAndSettle();
    await tester.tap(changeBackground);
    await tester.pumpAndSettle();
    final ripples = find.byKey(const ValueKey('chat-background-ripples'));
    await tester.ensureVisible(ripples);
    await tester.pumpAndSettle();
    await tester.tap(ripples);
    await tester.pumpAndSettle();
    final graySettings = SettingsController(store: store);
    addTearDown(graySettings.dispose);
    await tester.pump();
    expect(graySettings.themePreset, ThemePreset.basicGray);
    expect(graySettings.effectiveThemeMode, ThemeMode.dark);
    expect(graySettings.chatBackground, ChatBackground.ripples);

    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(chats, findsNothing);
    expect(find.text('Reports'), findsOneWidget);
    await tester.tap(find.text('My reports'));
    await tester.pumpAndSettle();
    expect(find.text('No reports yet'), findsOneWidget);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(chats, findsNothing);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(chats, findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    final queue = find.widgetWithText(AppActionRow, 'Moderation queue');
    await tester.scrollUntilVisible(
      queue,
      100,
      scrollable: find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getCenter(queue).dy, lessThan(tester.getTopLeft(chats).dy));
    await tester.tap(queue);
    await tester.pumpAndSettle();
    expect(find.text('Queue clear'), findsOneWidget);
    expect(chats, findsNothing);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets(
    'radial actions fan in from the menu button in English and Persian',
    (tester) async {
      _setViewport(tester, const Size(320, 780));
      final settings = await _openApp(tester, UserRole.student);
      final inbox = find.byType(ChatListPane);
      for (final language in ['en', 'fa']) {
        final changing = settings.setLocale(Locale(language));
        await tester.pumpAndSettle();
        await changing;
        final l10n = tester.element(inbox).l10n;
        final menu = find.byTooltip(l10n.chatNavigation);
        final profile = find.byTooltip(l10n.myProfile);
        final more = find.byTooltip(l10n.moreNavigation);
        final anchor = tester.getCenter(menu);
        await tester.tap(menu);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 55));
        final midway = (tester.getCenter(profile) - anchor).distance;
        await tester.pumpAndSettle();
        final first = tester.getCenter(profile) - anchor;
        final last = tester.getCenter(more) - anchor;
        expect(midway, inExclusiveRange(0.0, first.distance));
        expect(first.dx, language == 'en' ? isPositive : isNegative);
        expect(first.dy, isPositive);
        expect(last.dy, greaterThan(first.dy));
        expect(
          tester.getSize(more),
          const Size.square(RadialActionButton.diameter),
        );
        expect(find.byType(MessengerMark), findsOneWidget);

        final close = find.byTooltip(l10n.close);
        String? focusedAction() => FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<IconButton>()
            ?.tooltip;
        expect(close, findsOneWidget);
        expect(focusedAction(), l10n.close);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(focusedAction(), l10n.myProfile);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(more, findsNothing);
        expect(menu.hitTestable(), findsOneWidget);

        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.text(l10n.myProfile), findsOneWidget);
        await tester.tap(find.byType(AppBackButton));
        await tester.pumpAndSettle();

        await tester.tap(menu);
        await tester.pumpAndSettle();
        final moreStart = tester.getCenter(more);
        await tester.tap(more);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 70));
        expect(
          (tester.getCenter(more) - anchor).distance,
          lessThan((moreStart - anchor).distance),
        );
        await tester.pumpAndSettle();
        expect(more, findsNothing);
        final findById = find.widgetWithText(AppActionRow, l10n.findById);
        final panelIcon = find.descendant(
          of: findById,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is AppIcon && widget.icon == Icons.alternate_email,
          ),
        );
        expect(tester.widget<AppIcon>(panelIcon).size, AppIconSize.md);
        await tester.tap(close);
        await tester.pumpAndSettle();
      }
    },
  );
}

Future<void> _openNavigationPanel(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Open navigation'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('More destinations'));
  await tester.pumpAndSettle();
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
}

Future<SettingsController> _openApp(
  WidgetTester tester,
  UserRole role, {
  MemoryAppSettingsStore? store,
  CallMediaAdapter? media,
  bool Function(RequestOptions, RequestInterceptorHandler)? handleRequest,
}) async {
  final tokens = MemoryTokenStore()
    ..value = const StoredTokens(
      accessToken: 'access',
      refreshToken: 'refresh',
    );
  final settings = SettingsController(
    store:
        store ?? MemoryAppSettingsStore({SettingsController.localeKey: 'en'}),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsControllerProvider.overrideWith((_) => settings),
        tokenStoreProvider.overrideWithValue(tokens),
        accountCacheProvider.overrideWithValue(MemoryAccountCache()),
        authRepositoryProvider.overrideWithValue(ActiveAccountRepository(role)),
        callBootstrapProvider.overrideWithValue(false),
        if (media != null)
          callMediaAdapterProvider.overrideWith((ref) {
            ref.onDispose(media.dispose);
            return media;
          }),
        chatInitializationProvider.overrideWith((_) async {}),
        conversationsProvider.overrideWith((_) => Stream.value([])),
        apiClientProvider.overrideWith((ref) {
          final client = ApiClient(tokenStore: tokens);
          ref.onDispose(client.dio.close);
          client.dio.interceptors.add(
            InterceptorsWrapper(
              onRequest: (request, handler) {
                if (handleRequest?.call(request, handler) == true) return;
                final data = _responses[request.path];
                if (request.method != 'GET' || data == null) {
                  handler.reject(DioException(requestOptions: request));
                  return;
                }
                handler.resolve(
                  Response(
                    requestOptions: request,
                    data: data,
                    statusCode: 200,
                  ),
                );
              },
            ),
          );
          return client;
        }),
      ],
      child: const UniversityMessengerApp(),
    ),
  );
  await tester.pumpAndSettle();
  return settings;
}

class _TestCallMediaAdapter extends CallMediaAdapter {
  @override
  CallMediaConnection connection = CallMediaConnection.disconnected;
  @override
  bool microphoneEnabled = true;
  @override
  bool cameraEnabled = false;
  @override
  bool speakerEnabled = false;
  @override
  bool get hasLocalVideo => cameraEnabled;
  @override
  bool hasRemoteVideo = false;

  void setRemoteVideo(bool enabled) {
    hasRemoteVideo = enabled;
    notifyListeners();
  }

  @override
  Future<void> connect({
    required String url,
    required String token,
    required bool video,
  }) async {
    connection = CallMediaConnection.connected;
    cameraEnabled = video;
    notifyListeners();
  }

  @override
  Future<void> disconnect() async {
    if (connection == CallMediaConnection.disconnected) return;
    connection = CallMediaConnection.disconnected;
    cameraEnabled = false;
    notifyListeners();
  }

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    cameraEnabled = enabled;
    notifyListeners();
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    microphoneEnabled = enabled;
    notifyListeners();
  }

  @override
  Future<void> setSpeakerEnabled(bool enabled) async {
    speakerEnabled = enabled;
    notifyListeners();
  }

  @override
  Future<void> switchCamera() async {}

  @override
  Widget buildVideoView({required bool local, required Widget placeholder}) =>
      !local && hasRemoteVideo ? const Text('Remote video') : placeholder;
}

const _serviceRequest = {
  'id': 'request-1',
  'student_id': ActiveAccountRepository.accountId,
  'service_type_id': 'transcript',
  'status': 'in_review',
  'created_at': '2025-01-02T10:00:00Z',
  'updated_at': '2025-01-02T11:00:00Z',
};

const _responses = <String, Object>{
  '/reports/mine': <dynamic>[],
  '/moderation/reports': <dynamic>[],
  '/services/catalog': [
    {'id': 'transcript', 'name': 'Transcript', 'assignee_dept': 'Registry'},
  ],
  '/services/requests': [_serviceRequest],
  '/services/requests/request-1': _serviceRequest,
  '/services/requests/request-1/messages': [
    {
      'id': 'incoming',
      'sender_id': 'staff-1',
      'body': 'درخواست شما بررسی شد.',
      'created_at': '2025-01-02T10:30:00Z',
    },
    {
      'id': 'outgoing',
      'sender_id': ActiveAccountRepository.accountId,
      'body': 'Thank you.',
      'created_at': '2025-01-02T11:00:00Z',
    },
  ],
};
