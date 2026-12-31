import 'dart:ui' show PointerDeviceKind;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:university_messenger/app/app.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/app/theme/chat_background.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';
import 'package:university_messenger/core/storage/app_database.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_tabs.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/calls/presentation/call_providers.dart';
import 'package:university_messenger/features/chats/data/local_first_chat_repository.dart';
import 'package:university_messenger/features/chats/presentation/chat_list_pane.dart';

import 'support/active_account_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await Future.wait([
      (FontLoader('Vazirmatn')
            ..addFont(rootBundle.load('assets/fonts/Vazirmatn-Regular.ttf'))
            ..addFont(rootBundle.load('assets/fonts/Vazirmatn-Bold.ttf')))
          .load(),
      (FontLoader('Peyda')
            ..addFont(rootBundle.load('assets/fonts/Peyda-Regular.ttf'))
            ..addFont(rootBundle.load('assets/fonts/Peyda-Bold.ttf')))
          .load(),
      (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load(),
      (FontLoader('packages/shadcn_flutter/LucideIcons')..addFont(
            rootBundle.load(
              'packages/shadcn_flutter/lib/icons/LucideIcons.ttf',
            ),
          ))
          .load(),
    ]);
  });

  testWidgets('appearance carousel and patterns', (tester) async {
    await _setViewport(tester, const Size(390, 844));
    final harness = await _pumpActiveApp(tester, UserRole.student);
    final home = tester.element(find.text('See you at the library.'));
    final router = GoRouter.of(home);
    final settings = ProviderScope.containerOf(
      home,
      listen: false,
    ).read(settingsControllerProvider);
    await settings.setThemePreset(ThemePreset.basicPurple);
    await settings.setChatBackground(ChatBackground.stars);
    router.go('/settings/appearance');
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(UniversityMessengerApp),
      matchesGoldenFile('goldens/appearance.png'),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await harness.chats.dispose();
    await harness.database.close();
  });

  testWidgets('desktop chat core golden', (tester) async {
    await _setViewport(tester, const Size(1280, 720));
    final harness = await _pumpActiveApp(tester, UserRole.professor);
    expect(find.text('See you at the library.'), findsOneWidget);
    final group = find.widgetWithText(AppActionRow, 'Study Group · Algorithms');
    await tester.tap(group);
    await tester.pumpAndSettle();
    final tabs = DefaultTabController.of(
      tester.element(find.byType(AppSwipeTabs)),
    );
    expect(tabs.index, ChatCategory.all.index);
    expect(tester.widget<AppActionRow>(group).selected, isTrue);
    final title = find.widgetWithText(ToolbarTitle, 'Study Group · Algorithms');
    expect(title, findsOneWidget);
    final back = tester.getRect(find.byTooltip('Back'));
    final heading = tester.getRect(title);
    expect(heading.left, greaterThanOrEqualTo(back.right));
    expect(heading.center.dy, closeTo(back.center.dy, 0.1));
    await expectLater(
      find.byType(UniversityMessengerApp),
      matchesGoldenFile('goldens/chat_desktop.png'),
    );
    await tester.drag(
      find.byType(AppSwipeTabs),
      const Offset(-120, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Academic Channels').hitTestable());
    await tester.pumpAndSettle();
    expect(tabs.index, ChatCategory.academic.index);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await harness.chats.dispose();
    await harness.database.close();
  });

  testWidgets('compact chat list golden', (tester) async {
    await _setViewport(tester, const Size(390, 780));
    // Render the navigation island's shadow as it appears in the app.
    final savedShadowSetting = debugDisableShadows;
    debugDisableShadows = false;
    try {
      final harness = await _pumpActiveApp(tester, UserRole.student);
      expect(find.text('See you at the library.'), findsOneWidget);
      expect(find.byTooltip('University services'), findsOneWidget);
      await expectLater(
        find.byType(UniversityMessengerApp),
        matchesGoldenFile('goldens/chat_compact.png'),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await harness.chats.dispose();
      await harness.database.close();
    } finally {
      debugDisableShadows = savedShadowSetting;
    }
  });
}

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Future<({AppDatabase database, LocalFirstChatRepository chats})> _pumpActiveApp(
  WidgetTester tester,
  UserRole role,
) async {
  final tokenStore = MemoryTokenStore()
    ..value = const StoredTokens(
      accessToken: 'access',
      refreshToken: 'refresh',
    );
  final database = AppDatabase(NativeDatabase.memory());
  final chats = LocalFirstChatRepository(
    database: database,
    accountId: () => ActiveAccountRepository.accountId,
    demoMode: true,
  );
  await tester.runAsync(() async {
    await chats.initialize();
    // The demo seed uses the current time, which changes label and bubble widths.
    final timestamp = DateTime(2025, 1, 2, 11, 15).millisecondsSinceEpoch;
    await database.customStatement(
      'UPDATE messages SET created_at = ? + sequence * 60000',
      [timestamp],
    );
    await database.customStatement(
      'UPDATE conversations SET last_message_at = ? + last_sequence * 60000 '
      'WHERE last_message_at IS NOT NULL',
      [timestamp],
    );
  });
  final settings = SettingsController(
    store: MemoryAppSettingsStore({
      SettingsController.localeKey: 'en',
      SettingsController.fontKey: 'Vazirmatn',
    }),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsControllerProvider.overrideWith((ref) => settings),
        tokenStoreProvider.overrideWithValue(tokenStore),
        callBootstrapProvider.overrideWithValue(false),
        accountCacheProvider.overrideWithValue(MemoryAccountCache()),
        authRepositoryProvider.overrideWithValue(ActiveAccountRepository(role)),
        appDatabaseProvider.overrideWithValue(database),
        chatRepositoryProvider.overrideWithValue(chats),
      ],
      child: const UniversityMessengerApp(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  return (database: database, chats: chats);
}
