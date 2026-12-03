import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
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
import 'package:university_messenger/l10n/localization_extensions.dart';

import 'support/active_account_repository.dart';

void main() {
  testWidgets('diagnose selection settle', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 780);
    addTearDown(tester.view.reset);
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
    await tester.runAsync(chats.initialize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsControllerProvider.overrideWith((ref) {
            return SettingsController(
              store: MemoryAppSettingsStore({
                SettingsController.localeKey: 'en',
              }),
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
    await tester.tap(find.text('Groups'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study Group · Algorithms').first);
    await tester.pumpAndSettle();
    final bubble = find.textContaining('I uploaded the practice set.');
    final l10n = tester.element(bubble).l10n;

    await tester.longPress(bubble);
    await tester.pump();
    debugPrint('selected=${find.text(l10n.chatSelectedCount(1)).evaluate().length}');

    debugPrintScheduleFrameStacks = true;
    await tester.pump(const Duration(milliseconds: 16));
    debugPrintScheduleFrameStacks = false;
    debugPrint(
      'transient=${SchedulerBinding.instance.transientCallbackCount} '
      'scheduled=${tester.binding.hasScheduledFrame}',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await chats.dispose();
    await database.close();
  });
}
