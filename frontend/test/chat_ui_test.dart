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
import 'package:university_messenger/core/widgets/messenger_mark.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/data/demo_auth_repository.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/auth/presentation/auth_controller.dart';
import 'package:university_messenger/features/calls/presentation/call_providers.dart';
import 'package:university_messenger/features/chats/data/local_first_chat_repository.dart';
import 'package:university_messenger/features/chats/presentation/chat_list_pane.dart';
import 'package:university_messenger/features/chats/presentation/send_transition.dart';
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

    final header = find.widgetWithText(ToolbarTitle, 'Chats');
    expect(header, findsOneWidget);
    expect(find.text('Sara Ahmadi'), findsOneWidget);

    final chatsTab = find.byTooltip('Chats');
    final settingsTab = find.byTooltip('Settings');
    final contactsTab = find.byTooltip('Contacts');
    expect(find.text('Settings'), findsOneWidget);
    expect(find.bySemanticsLabel('Settings'), findsOneWidget);
    expect(find.byTooltip('University services'), findsNothing);
    expect(tester.getSize(settingsTab).height, greaterThanOrEqualTo(48));
    expect(tester.getRect(settingsTab).bottom, lessThan(screenHeight - 24));
    await tester.tap(find.byTooltip('Open navigation'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('My profile'));
    await tester.pumpAndSettle();
    expect(find.text('My profile'), findsOneWidget);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    await tester.tap(contactsTab);
    await tester.pumpAndSettle();
    expect(find.byType(DirectoryScreen), findsOneWidget);
    expect(
      tester.widget<shadcn.TextField>(find.byType(shadcn.TextField)).autofocus,
      isFalse,
    );
    expect(contactsTab, findsOneWidget);
    tester.view
      ..padding = const FakeViewPadding()
      ..viewInsets = const FakeViewPadding(bottom: keyboardHeight);
    await tester.pumpAndSettle();
    expect(chatsTab, findsNothing);
    tester.view
      ..resetViewInsets()
      ..padding = safeArea;
    await tester.pumpAndSettle();
    expect(chatsTab, findsOneWidget);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();

    final headerPosition = tester.getTopLeft(header);
    expect(tester.getCenter(header).dx, closeTo(screenWidth / 2, 0.1));
    final categoryBar = find.byType(AppSwipeTabs);
    int selectedCategoryIndex() =>
        DefaultTabController.of(tester.element(categoryBar)).index;
    final allMessages = find.text('All Messages');
    final personal = find.text('Personal Messages');
    final studyGroup = find.text('Study Group · Algorithms').hitTestable();
    final academicChannel = find.text('Professor Rahimi · Data Structures');
    expect(
      tester.getTopLeft(categoryBar).dy,
      greaterThan(tester.getBottomLeft(header).dy),
    );
    expect(selectedCategoryIndex(), ChatCategory.all.index);
    expect(
      tester.getCenter(allMessages).dx,
      lessThan(tester.getCenter(personal).dx),
    );
    expect(studyGroup, findsOneWidget);
    expect(academicChannel.hitTestable(), findsOneWidget);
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
    await tester.pumpAndSettle();
    expect(selectedCategoryIndex(), ChatCategory.personal.index);
    expect(find.text('Sara Ahmadi').hitTestable(), findsOneWidget);
    expect(studyGroup, findsNothing);

    await tester.tap(find.text('Groups'));
    await tester.pumpAndSettle();
    expect(studyGroup, findsOneWidget);
    expect(selectedCategoryIndex(), ChatCategory.groups.index);

    await tester.tap(find.text('Channels'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(
      pages.page,
      inExclusiveRange(ChatCategory.groups.index, ChatCategory.channels.index),
    );
    await tester.pumpAndSettle();
    expect(find.text('No channels yet'), findsOneWidget);
    expect(find.byTooltip('Create channel'), findsOneWidget);

    final menu = find.byTooltip('Open navigation');
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.byType(MessengerMark), findsOneWidget);
    expect(find.byTooltip('More destinations'), findsOneWidget);
    expect(chatsTab.hitTestable(), findsNothing);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(chatsTab, findsOneWidget);

    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More destinations'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find by ID'));
    await tester.pumpAndSettle();
    expect(find.byType(DirectoryScreen), findsOneWidget);
    expect(
      tester.widget<shadcn.TextField>(find.byType(shadcn.TextField)).autofocus,
      isTrue,
    );
    expect(chatsTab, findsNothing);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(chatsTab, findsOneWidget);
    expect(selectedCategoryIndex(), ChatCategory.channels.index);

    final showPersianInbox = settings.setLocale(const Locale('fa'));
    await tester.pumpAndSettle();
    await showPersianInbox;
    final persian = tester.element(categoryBar).l10n;
    final rtlHeader = find.widgetWithText(ToolbarTitle, persian.chats);
    final rtlHeaderPosition = tester.getCenter(rtlHeader);
    expect(rtlHeaderPosition.dx, closeTo(screenWidth / 2, 0.1));
    final rtlSwipe = await tester.startGesture(tester.getCenter(pageView));
    await rtlSwipe.moveBy(const Offset(40, 0));
    await rtlSwipe.moveBy(const Offset(145, 0));
    await tester.pump();
    final rtlPages = tester.widget<PageView>(pageView).controller!;
    expect(
      rtlPages.page,
      inExclusiveRange(
        ChatCategory.channels.index,
        ChatCategory.academic.index,
      ),
    );
    expect(tester.getCenter(rtlHeader), rtlHeaderPosition);
    await rtlSwipe.moveBy(const Offset(110, 0));
    await rtlSwipe.up();
    await tester.pumpAndSettle();
    expect(selectedCategoryIndex(), ChatCategory.academic.index);
    await tester.tap(find.text(persian.channels).hitTestable());
    await tester.pumpAndSettle();
    final showEnglishInbox = settings.setLocale(const Locale('en'));
    await tester.pumpAndSettle();
    await showEnglishInbox;

    await tester.tap(find.byTooltip('Search chats and messages'));
    await tester.pumpAndSettle();
    expect(chatsTab, findsNothing);
    final searchInput = find.byType(shadcn.TextField);
    await tester.enterText(searchInput, 'Algorithms');
    await tester.pumpAndSettle();
    expect(find.text('Study Group · Algorithms'), findsOneWidget);
    expect(find.text('Sara Ahmadi'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Study Group · Algorithms'), findsNothing);
    await tester.enterText(searchInput, 'dynamic programming');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Study Group · Algorithms'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'Does anyone want to review dynamic programming today?',
      ),
      findsOneWidget,
    );

    final input = find.byType(TextField);
    expect(tester.widget<TextField>(input).decoration?.hintText, 'Message');
    expect(chatsTab, findsNothing);
    expect(
      tester.getRect(input).bottom,
      lessThan(screenHeight - safeArea.bottom),
    );

    tester.view
      ..padding = const FakeViewPadding()
      ..viewInsets = const FakeViewPadding(bottom: keyboardHeight);
    await tester.pumpAndSettle();
    expect(chatsTab, findsNothing);
    expect(
      tester.getRect(input).bottom,
      lessThan(screenHeight - keyboardHeight),
    );
    await settings.setSendAnimationStyle(SendAnimationStyle.pop);
    await tester.enterText(input, 'I can join after class.');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Send message'));
    await tester.pump();
    for (
      var frame = 0;
      frame < 12 && find.byType(SendTransition).evaluate().isEmpty;
      frame++
    ) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(SendTransition), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(SendTransition), findsNothing);
    expect(find.textContaining('I can join after class.'), findsOneWidget);

    tester.view
      ..resetViewInsets()
      ..padding = safeArea;
    await tester.pumpAndSettle();
    expect(chatsTab, findsNothing);

    final sentBubble = find.textContaining('I can join after class.');
    final english = tester.element(sentBubble).l10n;
    final actionReply = find.text(english.chatReply);
    final actionPin = find.text(english.chatPinMessage);
    final actionDelete = find.text(english.delete);
    final cancelReply = find.byTooltip(english.cancel);
    await tester.tap(sentBubble, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(actionReply.hitTestable(), findsOneWidget);
    expect(actionPin.hitTestable(), findsOneWidget);
    expect(actionDelete.hitTestable(), findsOneWidget);
    final replyRect = tester.getRect(actionReply);
    expect(replyRect.top, greaterThanOrEqualTo(0));
    expect(replyRect.bottom, lessThanOrEqualTo(screenHeight));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(actionReply, findsNothing);

    await tester.tap(
      sentBubble,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    expect(actionReply.hitTestable(), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    Focus.of(tester.element(sentBubble)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(actionReply.hitTestable(), findsOneWidget);
    await tester.tap(actionReply);
    await tester.pumpAndSettle();
    await tester.tap(cancelReply);
    await tester.pumpAndSettle();

    Future<void> react(String emoji) async {
      await tester.tap(
        sentBubble,
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(emoji));
      await tester.pumpAndSettle();
    }

    await react('🔥');
    expect(find.text('\u2068🔥 1\u2069'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(english.chatRemoveReaction('🔥')));
    await tester.pumpAndSettle();
    expect(find.text('\u2068🔥 1\u2069'), findsNothing);
    await react('❤️');
    expect(find.text('\u2068❤️ 1\u2069'), findsOneWidget);
    await react('🔥');
    expect(find.text('\u2068❤️ 1\u2069'), findsNothing);
    expect(find.text('\u2068🔥 1\u2069'), findsOneWidget);

    final composer = find.byKey(const ValueKey('chat-composer'));
    final replySender = find.descendant(
      of: composer,
      matching: find.text('Mina Karimi'),
    );
    final replyPreview = find.descendant(of: composer, matching: sentBubble);
    await tester.drag(sentBubble, const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(replySender, findsNothing);
    expect(replyPreview, findsNothing);
    await tester.drag(sentBubble, const Offset(-100, 0));
    await tester.pumpAndSettle();
    expect(replySender, findsOneWidget);
    expect(replyPreview, findsOneWidget);
    await tester.tap(cancelReply);
    await tester.pumpAndSettle();

    await tester.longPress(sentBubble);
    await tester.pumpAndSettle();
    expect(find.text(english.chatSelectedCount(1)), findsOneWidget);
    expect(input, findsNothing);
    // In selection mode the row handles taps and ignores its text's pointers.
    final incoming = find.textContaining('I uploaded the practice set.');
    await tester.tapAt(tester.getCenter(incoming));
    await tester.pumpAndSettle();
    expect(find.text(english.chatSelectedCount(2)), findsOneWidget);
    expect(actionDelete, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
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
    await tester.pumpAndSettle();
    await toPersian;
    expect(Directionality.of(tester.element(input)), TextDirection.rtl);
    expectBubbleSides('مجموعهٔ تمرین‌ها را بارگذاری کردم.', TextDirection.rtl);
    final l10n = tester.element(sentBubble).l10n;
    final reaction = find.bySemanticsLabel(l10n.chatRemoveReaction('🔥'));
    expect(reaction, findsOneWidget);
    expect(tester.getCenter(reaction).dx, greaterThan(screenWidth / 2));
    expect(
      tester.getCenter(reaction).dy,
      greaterThan(tester.getBottomLeft(sentBubble).dy),
    );
    await tester.drag(sentBubble, const Offset(-100, 0));
    await tester.pumpAndSettle();
    expect(replySender, findsOneWidget);
    expect(replyPreview, findsOneWidget);
    await tester.tap(find.byTooltip(l10n.cancel));
    await tester.pumpAndSettle();
    final toEnglish = settings.setLocale(const Locale('en'));
    await tester.pumpAndSettle();
    await toEnglish;

    // Direct repository/database calls run in real async (like the other
    // repository calls in this test); mixing them into fake async after the
    // message menu has opened can deadlock drift's internal locks.
    final sent = (await tester.runAsync(
      () => database.select(database.messages).get(),
    ))!.singleWhere((item) => item.body == 'I can join after class.');
    await tester.tap(sentBubble);
    await tester.pumpAndSettle();
    await tester.tap(actionPin);
    await tester.pumpAndSettle();
    final pins = (await tester.runAsync(
      () => chats.watchPinned('demo-study').first,
    ))!;
    expect(pins.single.id, sent.id);
    await tester.runAsync(() => chats.setPinned('study-2', true));
    await tester.pumpAndSettle();
    final pinBanner = find.byTooltip('Pinned messages');
    expect(pinBanner, findsOneWidget);
    await tester.tap(pinBanner);
    await tester.pumpAndSettle();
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

    await tester.runAsync(() => chats.setPinned('study-2', false));
    await tester.pumpAndSettle();
    expect(
      find.text('Yes, after the 2 PM lecture works for me.'),
      findsNothing,
    );
    await tester.runAsync(() => chats.deleteMessage(sent.id));
    await tester.pumpAndSettle();
    expect(find.text('I can join after class.'), findsNothing);
    expect(find.text('No pinned messages'), findsOneWidget);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(pinBanner, findsNothing);
    expect(find.textContaining('I can join after class.'), findsNothing);
    expect(find.text('Message deleted'), findsNothing);
    expect(find.textContaining('I uploaded the practice set.'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('dynamic programming'), findsOneWidget);
    expect(find.text('Study Group · Algorithms'), findsOneWidget);
    expect(
      find.widgetWithText(AppActionRow, 'I uploaded the practice set.'),
      findsOneWidget,
    );
    expect(chatsTab, findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(chatsTab, findsOneWidget);
    expect(selectedCategoryIndex(), ChatCategory.channels.index);

    await tester.ensureVisible(personal);
    await tester.pumpAndSettle();
    await tester.tap(personal);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sara Ahmadi'));
    await tester.pumpAndSettle();
    final viewProfile = find.byTooltip('View profile');
    expect(viewProfile, findsOneWidget);
    await tester.tap(find.text('Sara Ahmadi'));
    await tester.pumpAndSettle();
    expect(find.byType(PeerProfileScreen), findsOneWidget);
    expect(find.text('Sara Ahmadi'), findsOneWidget);
    expect(find.text(english.lastSeenUnknown), findsOneWidget);
    expect(find.text('Change profile photo'), findsNothing);
    expect(chatsTab, findsNothing);
    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(viewProfile, findsOneWidget);
    expect(chatsTab, findsNothing);
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.byType(PeerProfileScreen), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(viewProfile, findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(chatsTab, findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await chats.dispose();
    await database.close();
  });
}
