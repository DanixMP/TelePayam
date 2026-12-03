import 'dart:ui' show PointerDeviceKind;

import 'package:drift/native.dart';
import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/app.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/core/storage/app_database.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_tabs.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/data/demo_auth_repository.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/auth/presentation/auth_controller.dart';
import 'package:university_messenger/features/calls/presentation/call_providers.dart';
import 'package:university_messenger/features/chats/data/local_first_chat_repository.dart';
import 'package:university_messenger/features/people/directory_screen.dart';
import 'package:university_messenger/features/people/profile_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

void main() {
  testWidgets('searches cached chats and sends a message', (tester) async {
    const screenWidth = 390.0;
    const screenHeight = 780.0;
    const keyboardHeight = 260.0;
    const safeArea = FakeViewPadding(bottom: 24);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(screenWidth, screenHeight)
      ..padding = safeArea
      ..viewPadding = safeArea;
    addTearDown(tester.view.reset);

    late AuthController auth;
    final tokenStore = MemoryTokenStore();
    await tester.runAsync(() async {
      auth = AuthController(
        repository: DemoAuthRepository(),
        tokenStore: tokenStore,
        accountCache: MemoryAccountCache(),
      );
      await Future<void>.delayed(Duration.zero);
      await auth.requestOtp('+989121234599');
      await auth.verifyOtp('123456');
      auth.stageProfessorProfile(
        const ProfessorProfileDraft(
          firstName: 'Mina',
          lastName: 'Karimi',
          department: 'Physics',
          title: 'Professor',
        ),
      );
      await auth.submitProfessorProfile();
    });

    final database = AppDatabase(NativeDatabase.memory());
    final chats = LocalFirstChatRepository(
      database: database,
      accountId: () => auth.state.account?.id,
      demoMode: true,
    );
    await tester.runAsync(chats.initialize);
    final settings = SettingsController(
      store: MemoryAppSettingsStore({SettingsController.localeKey: 'en'}),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsControllerProvider.overrideWith((ref) => settings),
          tokenStoreProvider.overrideWithValue(tokenStore),
          callBootstrapProvider.overrideWithValue(false),
          authControllerProvider.overrideWith((ref) => auth),
          appDatabaseProvider.overrideWithValue(database),
          chatRepositoryProvider.overrideWithValue(chats),
        ],
        child: const UniversityMessengerApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Chats'), findsOneWidget);
    expect(find.text('Sara Ahmadi'), findsOneWidget);

    final chatsTab = find.byTooltip('Chats');
    final profileTab = find.byTooltip('Profile');
    final contactsTab = find.byTooltip('Contacts');
    expect(find.text('Profile'), findsNothing);
    expect(find.bySemanticsLabel('Profile'), findsOneWidget);
    expect(find.byTooltip('University services'), findsNothing);
    expect(tester.getSize(profileTab).height, greaterThanOrEqualTo(48));
    expect(tester.getRect(profileTab).bottom, lessThan(screenHeight - 24));
    await tester.tap(profileTab);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text('My profile'), findsOneWidget);
    await tester.tap(contactsTab);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.byType(DirectoryScreen), findsOneWidget);
    expect(
      tester.widget<shadcn.TextField>(find.byType(shadcn.TextField)).autofocus,
      isFalse,
    );
    expect(contactsTab, findsOneWidget);
    tester.view
      ..padding = const FakeViewPadding()
      ..viewInsets = const FakeViewPadding(bottom: keyboardHeight);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(chatsTab, findsNothing);
    tester.view
      ..resetViewInsets()
      ..padding = safeArea;
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(chatsTab, findsOneWidget);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));

    final header = find.text('Chats');
    final headerPosition = tester.getTopLeft(header);
    expect(tester.getCenter(header).dx, closeTo(screenWidth / 2, 0.1));
    final categoryBar = find.byType(AppSwipeTabs);
    expect(
      tester.getTopLeft(categoryBar).dy,
      greaterThan(tester.getBottomLeft(header).dy),
    );
    final pageView = find.descendant(
      of: find.byType(TabBarView),
      matching: find.byType(PageView),
    );
    final pages = tester.widget<PageView>(pageView).controller!;
    final swipe = await tester.startGesture(tester.getCenter(pageView));
    await swipe.moveBy(const Offset(-40, 0));
    await swipe.moveBy(const Offset(-145, 0));
    await tester.pump();
    expect(pages.page, inExclusiveRange(0.0, 1.0));
    expect(tester.getTopLeft(header), headerPosition);
    await swipe.moveBy(const Offset(-110, 0));
    await swipe.up();
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text('Study Group · Algorithms').hitTestable(), findsOneWidget);
    expect(DefaultTabController.of(tester.element(categoryBar)).index, 1);

    await tester.tap(find.text('Channels'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(pages.page, inExclusiveRange(1.0, 2.0));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text('No channels yet'), findsOneWidget);
    expect(find.byTooltip('Create channel'), findsOneWidget);

    final menu = find.byTooltip('Open navigation');
    await tester.tap(menu);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text('Telepayam'), findsOneWidget);
    expect(find.byTooltip('More destinations'), findsOneWidget);
    expect(chatsTab.hitTestable(), findsNothing);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(chatsTab, findsOneWidget);

    await tester.tap(menu);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    await tester.tap(find.byTooltip('More destinations'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    await tester.tap(find.text('Find by ID'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.byType(DirectoryScreen), findsOneWidget);
    expect(
      tester.widget<shadcn.TextField>(find.byType(shadcn.TextField)).autofocus,
      isTrue,
    );
    expect(chatsTab, findsNothing);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(chatsTab, findsOneWidget);
    expect(DefaultTabController.of(tester.element(categoryBar)).index, 2);

    final showPersianInbox = settings.setLocale(const Locale('fa'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    await showPersianInbox;
    final persian = tester.element(categoryBar).l10n;
    final rtlHeader = find.text(persian.chats);
    final rtlHeaderPosition = tester.getCenter(rtlHeader);
    expect(rtlHeaderPosition.dx, closeTo(screenWidth / 2, 0.1));
    final rtlSwipe = await tester.startGesture(tester.getCenter(pageView));
    await rtlSwipe.moveBy(const Offset(40, 0));
    await rtlSwipe.moveBy(const Offset(145, 0));
    await tester.pump();
    final rtlPages = tester.widget<PageView>(pageView).controller!;
    expect(rtlPages.page, inExclusiveRange(2.0, 3.0));
    expect(tester.getCenter(rtlHeader), rtlHeaderPosition);
    await rtlSwipe.moveBy(const Offset(110, 0));
    await rtlSwipe.up();
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(DefaultTabController.of(tester.element(categoryBar)).index, 3);
    await tester.tap(find.text(persian.channels).hitTestable());
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    final showEnglishInbox = settings.setLocale(const Locale('en'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    await showEnglishInbox;

    await tester.tap(find.byTooltip('Search chats and messages'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(chatsTab, findsNothing);
    final input = find.byType(shadcn.TextField);
    await tester.enterText(input, 'Algorithms');
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text('Study Group · Algorithms'), findsOneWidget);
    expect(find.text('Sara Ahmadi'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text('Study Group · Algorithms'), findsNothing);
    await tester.enterText(input, 'dynamic programming');
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));

    await tester.tap(find.text('Study Group · Algorithms'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(
      find.textContaining(
        'Does anyone want to review dynamic programming today?',
      ),
      findsOneWidget,
    );

    expect(
      find.descendant(of: input, matching: find.text('Message')),
      findsOneWidget,
    );
    expect(chatsTab, findsNothing);
    expect(
      tester.getRect(input).bottom,
      lessThan(screenHeight - safeArea.bottom),
    );

    tester.view
      ..padding = const FakeViewPadding()
      ..viewInsets = const FakeViewPadding(bottom: keyboardHeight);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(chatsTab, findsNothing);
    expect(
      tester.getRect(input).bottom,
      lessThan(screenHeight - keyboardHeight),
    );
    await tester.enterText(input, 'I can join after class.');
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.textContaining('I can join after class.'), findsOneWidget);

    tester.view
      ..resetViewInsets()
      ..padding = safeArea;
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(chatsTab, findsNothing);

    final sentBubble = find.textContaining('I can join after class.');
    final english = tester.element(sentBubble).l10n;
    final actionReply = find.byTooltip(english.chatReply);
    final actionPin = find.byTooltip(english.chatPinMessage);
    final actionDelete = find.byTooltip(english.delete);
    final actionClose = find.byTooltip(english.close);
    final cancelReply = find.byTooltip(english.cancel);
    await tester.tap(sentBubble, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    final center = tester.getCenter(actionClose);
    final radius = (tester.getCenter(actionReply) - center).distance;
    expect(radius, greaterThan(48));
    expect((tester.getCenter(actionPin) - center).distance, closeTo(radius, 1));
    expect(actionDelete.hitTestable(), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(actionReply, findsNothing);

    await tester.tap(
      sentBubble,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(actionReply.hitTestable(), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));

    Focus.of(tester.element(sentBubble)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(actionReply.hitTestable(), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text(english.chatReply), findsOneWidget);
    await tester.tap(cancelReply);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));

    final sentRow = find
        .ancestor(
          of: sentBubble,
          matching: find.byWidgetPredicate(
            (widget) => widget is Column && widget.key is GlobalKey,
          ),
        )
        .first;
    final addReaction = find.descendant(
      of: sentRow,
      matching: find.byType(PopupMenuButton<String>),
    );
    expect(
      tester.getTopLeft(addReaction).dy,
      greaterThan(tester.getBottomLeft(sentBubble).dy),
    );
    await tester.tap(addReaction);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    await tester.tap(find.text('🎉'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text('\u2068🎉 1\u2069'), findsOneWidget);
    await tester.tap(find.byTooltip(english.chatRemoveReaction('🎉')));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text('\u2068🎉 1\u2069'), findsNothing);
    await tester.tap(addReaction);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    await tester.tap(find.text('❤️'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text('\u2068❤️ 1\u2069'), findsOneWidget);
    await tester.tap(addReaction);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    await tester.tap(find.text('🎉'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text('\u2068❤️ 1\u2069'), findsNothing);
    expect(find.text('\u2068🎉 1\u2069'), findsOneWidget);

    await tester.drag(sentBubble, const Offset(100, 0));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text(english.chatReply), findsNothing);
    await tester.drag(sentBubble, const Offset(-100, 0));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text(english.chatReply), findsOneWidget);
    await tester.tap(cancelReply);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));

    await tester.longPress(sentBubble);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text(english.chatSelectedCount(1)), findsOneWidget);
    expect(input, findsNothing);
    await tester.tap(find.textContaining('I uploaded the practice set.'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text(english.chatSelectedCount(2)), findsOneWidget);
    expect(actionDelete, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(input, findsOneWidget);

    void expectBubbleSides(String incoming, TextDirection direction) {
      final incomingBubble = find.textContaining(incoming);
      final outgoingBubble = find.textContaining('I can join after class.');
      expect(tester.getCenter(incomingBubble).dx, lessThan(screenWidth / 2));
      expect(tester.getCenter(outgoingBubble).dx, greaterThan(screenWidth / 2));
      expect(Directionality.of(tester.element(incomingBubble)), direction);
      expect(
        Directionality.of(tester.element(outgoingBubble)),
        TextDirection.ltr,
      );
    }

    expectBubbleSides('I uploaded the practice set.', TextDirection.ltr);
    final toPersian = settings.setLocale(const Locale('fa'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    await toPersian;
    expect(Directionality.of(tester.element(input)), TextDirection.rtl);
    expectBubbleSides('مجموعهٔ تمرین‌ها را بارگذاری کردم.', TextDirection.rtl);
    final l10n = tester.element(addReaction).l10n;
    final reaction = find.byTooltip(l10n.chatRemoveReaction('🎉'));
    expect(reaction, findsOneWidget);
    expect(tester.getCenter(reaction).dx, greaterThan(screenWidth / 2));
    expect(
      tester.getCenter(reaction).dy,
      greaterThan(tester.getBottomLeft(sentBubble).dy),
    );
    await tester.drag(sentBubble, const Offset(-100, 0));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text(l10n.chatReply), findsOneWidget);
    await tester.tap(find.byTooltip(l10n.cancel));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    final toEnglish = settings.setLocale(const Locale('en'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    await toEnglish;

    final sent = (await database.select(database.messages).get()).singleWhere(
      (item) => item.body == 'I can join after class.',
    );
    await tester.tap(sentBubble);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    await tester.tap(actionPin);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect((await chats.watchPinned('demo-study').first).single.id, sent.id);
    await chats.setPinned('study-2', true);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    final pinBanner = find.byTooltip('Pinned messages');
    expect(pinBanner, findsOneWidget);
    await tester.tap(pinBanner);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    final pinnedTitle = find.byType(ToolbarTitle);
    expect(tester.getCenter(pinnedTitle).dx, closeTo(screenWidth / 2, 0.1));
    expect(
      find.descendant(of: pinnedTitle, matching: find.text('2')),
      findsOneWidget,
    );
    expect(find.text('I can join after class.'), findsOneWidget);
    expect(
      find.text('Yes, after the 2 PM lecture works for me.'),
      findsOneWidget,
    );

    await chats.setPinned('study-2', false);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(
      find.text('Yes, after the 2 PM lecture works for me.'),
      findsNothing,
    );
    await chats.deleteMessage(sent.id);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text('I can join after class.'), findsNothing);
    expect(find.text('No pinned messages'), findsOneWidget);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(pinBanner, findsNothing);
    expect(find.textContaining('I can join after class.'), findsNothing);
    expect(find.text('Message deleted'), findsNothing);
    expect(find.textContaining('I uploaded the practice set.'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.text('dynamic programming'), findsOneWidget);
    expect(find.text('Study Group · Algorithms'), findsOneWidget);
    expect(
      find.widgetWithText(AppActionRow, 'I uploaded the practice set.'),
      findsOneWidget,
    );
    expect(chatsTab, findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(chatsTab, findsOneWidget);
    expect(DefaultTabController.of(tester.element(categoryBar)).index, 2);

    final personal = find.text('Personal Messages');
    await tester.ensureVisible(personal);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    await tester.tap(personal);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    await tester.tap(find.text('Sara Ahmadi'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    final viewProfile = find.byTooltip('View profile');
    expect(viewProfile, findsOneWidget);
    await tester.tap(find.text('Sara Ahmadi'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.byType(PeerProfileScreen), findsOneWidget);
    expect(find.text('Sara Ahmadi'), findsOneWidget);
    expect(find.text('Last seen unavailable'), findsOneWidget);
    expect(find.text('Change profile photo'), findsNothing);
    expect(chatsTab, findsNothing);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(viewProfile, findsOneWidget);
    expect(chatsTab, findsNothing);
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(find.byType(PeerProfileScreen), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(viewProfile, findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    expect(chatsTab, findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await chats.dispose();
    await database.close();
  });
}
