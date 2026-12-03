import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/app.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/core/storage/app_database.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/data/demo_auth_repository.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/auth/presentation/auth_controller.dart';
import 'package:university_messenger/features/calls/presentation/call_providers.dart';
import 'package:university_messenger/features/chats/data/local_first_chat_repository.dart';

void main() {
  testWidgets('searches cached chats and sends a message', (tester) async {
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
    expect(find.text('Study Group · Algorithms'), findsOneWidget);

    await tester.tap(find.byTooltip('Search chats and messages'));
    await tester.pumpAndSettle();
    final input = find.byType(shadcn.TextField);
    await tester.enterText(input, 'Algorithms');
    await tester.pumpAndSettle();
    expect(find.text('Study Group · Algorithms'), findsOneWidget);
    expect(find.text('Sara Ahmadi'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Study Group · Algorithms'), findsNothing);
    await tester.enterText(input, 'dynamic programming');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Study Group · Algorithms'));
    await tester.pumpAndSettle();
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
    await tester.enterText(input, 'I can join after class.');
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(find.textContaining('I can join after class.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await chats.dispose();
    await database.close();
  });
}
