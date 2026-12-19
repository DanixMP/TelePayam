import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:university_messenger/app/app.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/core/storage/app_database.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/calls/presentation/call_providers.dart';
import 'package:university_messenger/features/chats/data/local_first_chat_repository.dart';
import 'package:university_messenger/features/chats/presentation/chat_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

import 'support/active_account_repository.dart';

void main() {
  testWidgets('message actions open a floating menu beside the bubble', (
    tester,
  ) async {
    final harness = await _openScrolledChat(tester);
    final message = _message(20);
    final l10n = tester.element(message).l10n;
    await tester.tap(message);
    await tester.pumpAndSettle();

    for (final label in [
      l10n.chatReply,
      l10n.chatForward,
      l10n.copy,
      l10n.chatPinMessage,
      l10n.chatSelectMessage,
    ]) {
      expect(find.text(label), findsOneWidget);
    }

    // Every row stays inside the phone viewport.
    for (final label in [l10n.chatReply, l10n.chatSelectMessage]) {
      final rect = tester.getRect(find.text(label));
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(780));
    }

    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.text(l10n.chatReply), findsNothing);
    await _close(harness, tester);
  });

  testWidgets('selecting messages keeps the tapped message in place', (
    tester,
  ) async {
    final harness = await _openScrolledChat(tester);
    final message = _message(20);
    final l10n = tester.element(message).l10n;
    final start = tester.getRect(message);

    await tester.tap(message);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.chatSelectMessage));
    await tester.pumpAndSettle();
    expect(find.text(l10n.chatSelectedCount(1)), findsOneWidget);
    expect(_message(20), findsOneWidget);
    expect(tester.getRect(message), start);

    final next = _message(21);
    final nextStart = tester.getRect(next);
    // While selecting, the bubble ignores pointers and the row's gesture
    // detector takes the tap, so the text itself is not in the hit path.
    await tester.tap(next, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text(l10n.chatSelectedCount(2)), findsOneWidget);
    expect(tester.getRect(message), start);
    expect(tester.getRect(next), nextStart);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text(l10n.chatSelectedCount(2)), findsNothing);
    expect(tester.getRect(message), start);

    await tester.longPress(message);
    await tester.pumpAndSettle();
    expect(find.text(l10n.chatSelectedCount(1)), findsOneWidget);
    expect(tester.getRect(message), start);
    await _close(harness, tester);
  });
}

Finder _message(int number) => find.textContaining('History message $number.');

Future<({AppDatabase database, LocalFirstChatRepository chats})>
_openScrolledChat(WidgetTester tester) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(390, 780);
  addTearDown(tester.view.reset);

  final tokenStore = MemoryTokenStore()
    ..value = const StoredTokens(accessToken: 'access', refreshToken: 'refresh');
  final database = AppDatabase(NativeDatabase.memory());
  final chats = LocalFirstChatRepository(
    database: database,
    accountId: () => ActiveAccountRepository.accountId,
    demoMode: true,
  );
  await tester.runAsync(() async {
    await chats.initialize();
    await database.batch((batch) {
      batch.insertAll(database.messages, [
        for (var i = 1; i <= 40; i++)
          MessagesCompanion.insert(
            id: 'history-$i',
            conversationId: 'demo-sara',
            senderId: ActiveAccountRepository.accountId,
            status: 'sent',
            body: Value('History message $i.'),
            sequence: Value(i),
            createdAt: DateTime.utc(2025, 1, 2, 12, i).millisecondsSinceEpoch,
          ),
      ]);
    });
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsControllerProvider.overrideWith((ref) {
          return SettingsController(
            store: MemoryAppSettingsStore({SettingsController.localeKey: 'en'}),
          );
        }),
        tokenStoreProvider.overrideWithValue(tokenStore),
        accountCacheProvider.overrideWithValue(MemoryAccountCache()),
        authRepositoryProvider.overrideWithValue(
          ActiveAccountRepository(UserRole.professor),
        ),
        callBootstrapProvider.overrideWithValue(false),
        appDatabaseProvider.overrideWithValue(database),
        chatRepositoryProvider.overrideWithValue(chats),
      ],
      child: const UniversityMessengerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sara Ahmadi'));
  await tester.pumpAndSettle();

  final history = find.descendant(
    of: find.byType(ChatScreen),
    matching: find.byType(ListView),
  );
  tester.widget<ListView>(history).controller!.jumpTo(0);
  await tester.pump();
  final message = _message(20);
  await tester.scrollUntilVisible(
    message,
    400,
    scrollable: find.descendant(of: history, matching: find.byType(Scrollable)),
  );
  await Scrollable.ensureVisible(tester.element(message), alignment: .4);
  await tester.pumpAndSettle();
  return (database: database, chats: chats);
}

Future<void> _close(
  ({AppDatabase database, LocalFirstChatRepository chats}) harness,
  WidgetTester tester,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
  await harness.chats.dispose();
  await harness.database.close();
}
