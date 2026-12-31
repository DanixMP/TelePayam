import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:university_messenger/core/network/realtime_client.dart';
import 'package:university_messenger/core/storage/app_database.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/chats/chat_strings.dart';
import 'package:university_messenger/features/chats/data/chat_api.dart';
import 'package:university_messenger/features/chats/data/local_first_chat_repository.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/l10n/generated/app_localizations_en.dart';
import 'package:university_messenger/l10n/generated/app_localizations_fa.dart';

// Both legacy schemas predate the archive, pin and sender columns.
const _columnsAddedAfterV6 = [
  'archived_at',
  'pinned_at',
  'last_message_sender_id',
  'last_message_sender_name',
];

void main() {
  late AppDatabase database;
  late LocalFirstChatRepository repository;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    repository = LocalFirstChatRepository(
      database: database,
      accountId: () => 'demo-user',
      demoMode: true,
    );
    await repository.initialize();
  });

  tearDown(() async {
    await repository.dispose();
    await database.close();
  });

  test('seeds and searches local conversation/message data', () async {
    final conversations = await repository.watchConversations().first;
    expect(conversations, hasLength(3));

    final results = await repository
        .watchConversations(query: 'practice set')
        .first;
    expect(results.single.id, 'demo-study');
  });

  test(
    'v4 cache distinguishes generated previews from authored text',
    () async {
      final dir = await Directory.systemTemp.createTemp('messenger-cache-test');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/cache.sqlite');
      final legacy = AppDatabase(NativeDatabase(file));
      final previews = {
        'image': (preview: 'Image', body: null, deletedAt: null),
        'authored': (preview: 'Image', body: 'Image', deletedAt: null),
        'deleted': (preview: 'Message deleted', body: null, deletedAt: 200),
        'unknown': (preview: 'Image', body: null, deletedAt: null),
        'pending': (
          preview: 'Image',
          body: 'Previous message',
          deletedAt: null,
        ),
      };
      try {
        await legacy.batch((batch) {
          for (final entry in previews.entries) {
            final preview = entry.value;
            batch.insert(
              legacy.conversations,
              ConversationsCompanion.insert(
                id: entry.key,
                type: 'dm',
                ownerId: 'demo-user',
                updatedAt: 100,
                lastSequence: const Value(1),
                lastMessageBody: Value(preview.preview),
                lastMessageAt: Value(entry.key == 'pending' ? 200 : 100),
              ),
            );
            if (entry.key == 'unknown') continue;
            batch.insert(
              legacy.messages,
              MessagesCompanion.insert(
                id: 'message-${entry.key}',
                conversationId: entry.key,
                senderId: 'demo-user',
                status: 'sent',
                createdAt: 100,
                sequence: const Value(1),
                type: Value(entry.key == 'image' ? 'image' : 'text'),
                body: Value(preview.body),
                deletedAt: Value(preview.deletedAt),
              ),
            );
          }
          batch.insert(
            legacy.messages,
            MessagesCompanion.insert(
              id: 'local:pending',
              conversationId: 'pending',
              senderId: 'demo-user',
              clientMessageId: const Value('pending'),
              type: const Value('image'),
              status: 'failed',
              createdAt: 200,
            ),
          );
          batch.insert(
            legacy.conversations,
            ConversationsCompanion.insert(
              id: 'saved',
              type: 'dm',
              title: const Value('Saved messages'),
              memberCount: const Value(1),
              ownerId: 'demo-user',
              updatedAt: 100,
            ),
          );
        });
        await legacy.customStatement(
          'ALTER TABLE conversations DROP COLUMN last_message_type',
        );
        await legacy.customStatement(
          'ALTER TABLE conversations DROP COLUMN last_message_edited_at',
        );
        await legacy.customStatement(
          'ALTER TABLE conversations DROP COLUMN is_saved_messages',
        );
        await legacy.customStatement(
          'ALTER TABLE conversations DROP COLUMN last_message_sequence',
        );
        await legacy.customStatement(
          'ALTER TABLE cached_users DROP COLUMN profile_details',
        );
        for (final column in ['my_reaction', 'reaction_version']) {
          await legacy.customStatement(
            'ALTER TABLE messages DROP COLUMN $column',
          );
        }
        for (final column in _columnsAddedAfterV6) {
          await legacy.customStatement(
            'ALTER TABLE conversations DROP COLUMN $column',
          );
        }
        await legacy.customStatement('PRAGMA user_version = 4');
      } finally {
        await legacy.close();
      }

      final upgraded = AppDatabase(NativeDatabase(file));
      addTearDown(upgraded.close);
      final rows = await upgraded.select(upgraded.conversations).get();
      expect(
        {for (final row in rows) row.id: row.lastMessageType},
        {
          'image': 'image',
          'deleted': 'deleted',
          'authored': null,
          'unknown': null,
          'pending': null,
          'saved': null,
        },
      );
      expect(
        rows.singleWhere((row) => row.id == 'saved').isSavedMessages,
        isTrue,
      );
      expect(
        rows.singleWhere((row) => row.id == 'authored').lastMessageBody,
        'Image',
      );
      final pending = rows.singleWhere((row) => row.id == 'pending');
      expect(pending.lastMessageBody, 'Previous message');
      expect(pending.lastMessageAt, 100);
      expect(pending.lastMessageSequence, 1);
      final migrated = LocalFirstChatRepository(
        database: upgraded,
        accountId: () => 'demo-user',
      );
      addTearDown(migrated.dispose);
      final deleted = (await migrated.watchConversations().first).singleWhere(
        (chat) => chat.id == 'deleted',
      );
      expect(chatPreview(AppLocalizationsEn(), deleted), isNull);
      expect(await upgraded.select(upgraded.messages).get(), hasLength(5));
    },
  );

  test(
    'v6 account cache retains its avatar and stores profile details',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'messenger-profile-test',
      );
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/cache.sqlite');
      const accountJson = {
        'id': 'demo-user',
        'phone': '+989121234567',
        'role': 'student',
        'status': 'active',
        'avatar_id': 'existing-avatar',
      };
      final legacy = AppDatabase(NativeDatabase(file));
      try {
        await DriftAccountCache(legacy).write(Account.fromJson(accountJson));
        await legacy.customStatement(
          'ALTER TABLE cached_users DROP COLUMN profile_details',
        );
        for (final column in ['my_reaction', 'reaction_version']) {
          await legacy.customStatement(
            'ALTER TABLE messages DROP COLUMN $column',
          );
        }
        for (final column in _columnsAddedAfterV6) {
          await legacy.customStatement(
            'ALTER TABLE conversations DROP COLUMN $column',
          );
        }
        await legacy.customStatement('PRAGMA user_version = 6');
      } finally {
        await legacy.close();
      }

      final upgraded = AppDatabase(NativeDatabase(file));
      addTearDown(upgraded.close);
      final cache = DriftAccountCache(upgraded);
      final previous = (await cache.read())!;
      expect(previous.profilePhotoIds, ['existing-avatar']);
      expect(previous.profile.toJson(), const ProfileDetails().toJson());
      expect(
        await upgraded
            .customSelect('PRAGMA user_version')
            .getSingle()
            .then((row) => row.read<int>('user_version')),
        upgraded.schemaVersion,
      );

      final updated = Account.fromJson({
        ...accountJson,
        'profile_photo_ids': ['existing-avatar', 'second-photo'],
        'banner_preset': 'garden',
        'birthday': '2000-02-29',
        'hide_presence': true,
        'share_birthday': true,
        'share_profile_media': false,
      });
      await cache.write(updated);
      final cached = (await cache.read())!;
      expect(cached.avatarId, 'existing-avatar');
      expect(cached.profile.toJson(), updated.profile.toJson());
    },
  );

  test('optimistic text message is reconciled and leaves the outbox', () async {
    await repository.sendText('demo-study', 'A new local-first message');

    final messages = await repository.watchMessages('demo-study').first;
    expect(messages.last.body, 'A new local-first message');
    expect(messages.last.delivery, MessageDelivery.sent);
    expect(await database.select(database.outbox).get(), isEmpty);
  });

  test(
    'late acknowledgements and refreshes cannot restore an older preview',
    () async {
      final api = _ControlledChatApi();
      final synced = LocalFirstChatRepository(
        database: database,
        accountId: () => 'demo-user',
        api: api,
      );
      final sends = StreamIterator(api.sends.stream);
      addTearDown(synced.dispose);
      addTearDown(api.sends.close);
      addTearDown(sends.cancel);

      Future<ChatConversation> study() async =>
          (await synced.watchConversations().first).firstWhere(
            (item) => item.id == 'demo-study',
          );
      final fa = AppLocalizationsFa();
      final snapshot = await study();
      final photo = synced.sendMessage(
        'demo-study',
        type: 'image',
        attachmentIds: ['photo'],
      );
      expect(await sends.moveNext(), isTrue);
      final acknowledgePhoto = sends.current;
      expect(chatPreview(fa, await study()), fa.photo);

      final text = synced.sendText('demo-study', 'Photo');
      expect(await sends.moveNext(), isTrue);
      expect(chatPreview(fa, await study()), 'Photo');
      final refresh = synced.refreshConversations();

      sends.current(5);
      await text;
      acknowledgePhoto(4);
      await photo;
      api.listResponse.complete([snapshot]);
      await refresh;

      final latest = await study();
      expect(latest.lastSequence, 5);
      expect(latest.lastMessageType, isNull);
      expect(chatPreview(fa, latest), 'Photo');
      expect(await database.select(database.outbox).get(), isEmpty);
    },
  );

  test(
    'a refresh at the same sequence preserves edits and the read marker',
    () async {
      final api = _ControlledChatApi();
      final synced = LocalFirstChatRepository(
        database: database,
        accountId: () => 'demo-user',
        api: api,
      );
      addTearDown(synced.dispose);

      Future<ChatConversation> study() async =>
          (await synced.watchConversations().first).firstWhere(
            (item) => item.id == 'demo-study',
          );
      final snapshot = await study();
      final fa = AppLocalizationsFa();
      final original = (await synced.watchMessages('demo-study').first).last;
      final refresh = synced.refreshConversations();
      await repository.editMessage('study-3', 'Photo');
      await repository.markRead('demo-study', snapshot.lastSequence);
      api.listResponse.complete([snapshot]);
      await refresh;

      final edited = await study();
      expect(chatPreview(fa, edited), 'Photo');
      expect(edited.unreadCount, 0);

      api.messages = [original];
      await synced.loadRecentMessages('demo-study');
      expect(
        (await synced.watchMessages('demo-study').first).last.body,
        'Photo',
      );

      final revised = ChatConversation.fromJson({
        'id': edited.id,
        'type': edited.type.name,
        'title': edited.title,
        'owner_id': edited.ownerId,
        'last_seq': edited.lastSequence,
        'last_read_seq': edited.lastReadSequence,
        'last_message_body': 'Revised on another device',
        'last_message_at': edited.lastMessageAt!.toUtc().toIso8601String(),
        'last_message_edited_at': edited.lastMessageEditedAt!
            .add(const Duration(seconds: 1))
            .toUtc()
            .toIso8601String(),
        'updated_at': edited.updatedAt.toUtc().toIso8601String(),
      });
      api.listResponse = Completer<List<ChatConversation>>()
        ..complete([revised]);
      await synced.refreshConversations();
      expect(chatPreview(fa, await study()), 'Revised on another device');

      api.listResponse = Completer<List<ChatConversation>>();
      final afterDelete = synced.refreshConversations();
      await repository.deleteMessage('study-3');
      api.listResponse.complete([edited]);
      await afterDelete;
      await synced.loadRecentMessages('demo-study');
      final fallback = await study();
      expect(chatPreview(fa, fallback), fa.chatDemoStudyTwo);
      expect(fallback.lastMessageSequence, 2);
      expect(fallback.lastSequence, 3);
      expect(fallback.lastReadSequence, 3);
      expect(
        (await synced.watchMessages('demo-study').first).last.deletedAt,
        isNotNull,
      );
    },
  );

  test('deleted inbox tails survive newer previews and late history', () async {
    // Simulate a legacy inbox deletion for a message that was never cached.
    await database.customStatement('''
      UPDATE conversations SET last_sequence = 4, last_message_sequence = 4,
        last_message_body = 'Message deleted', last_message_type = 'deleted'
      WHERE id = 'demo-study'
    ''');
    final api = _ControlledChatApi();
    final synced = LocalFirstChatRepository(
      database: database,
      accountId: () => 'demo-user',
      api: api,
    );
    addTearDown(synced.dispose);
    const chatId = 'demo-study';
    final en = AppLocalizationsEn();
    Future<ChatConversation> study() async =>
        (await synced.watchConversations().first).singleWhere(
          (chat) => chat.id == chatId,
        );
    Future<void> refresh(int cursor, int sequence, String? body) async {
      api.listResponse = Completer<List<ChatConversation>>()
        ..complete([
          ChatConversation.fromJson({
            'id': chatId,
            'type': 'group',
            'owner_id': 'student-2',
            'last_seq': cursor,
            'last_read_seq': 2,
            'last_message_seq': sequence,
            'last_message_body': body,
          }),
        ]);
      await synced.refreshConversations();
    }

    await refresh(6, 5, 'Preview without cached history');
    expect(chatPreview(en, await study()), 'Preview without cached history');
    await refresh(7, 7, 'New message');
    api.messages = [
      for (final sequence in [4, 6])
        ChatMessage(
          id: 'old-$sequence',
          conversationId: chatId,
          sequence: sequence,
          senderId: 'student-2',
          type: 'text',
          body: 'Deleted while the history request was in flight',
          createdAt: DateTime.now(),
          delivery: MessageDelivery.sent,
        ),
    ];
    await synced.loadRecentMessages(chatId);
    expect(api.lastBeforeSequence, 8);
    expect(
      (await synced.watchMessages(chatId).first)
          .where((item) => item.deletedAt != null)
          .map((item) => item.sequence),
      unorderedEquals([4, 6]),
    );
    expect(chatPreview(en, await study()), 'New message');

    await refresh(7, 5, 'Previous live message');
    await refresh(7, 7, 'Stale inbox response');
    expect(chatPreview(en, await study()), 'Previous live message');
    await refresh(7, 0, null);
    final empty = await study();
    expect(chatPreview(en, empty), isNull);
    expect(empty.lastMessageAt, isNull);
    expect(empty.lastSequence, 7);
    expect(empty.lastReadSequence, 2);
    expect(
      (await synced.watchMessages(chatId).first).every(
        (item) => item.deletedAt != null,
      ),
      isTrue,
    );
  });

  test(
    'watched pins apply realtime changes and reject stale responses',
    () async {
      const chatId = 'demo-study';
      final api = _ControlledChatApi()..listResponse.complete([]);
      final realtime = _TestRealtime();
      final synced = LocalFirstChatRepository(
        database: database,
        accountId: () => 'demo-user',
        api: api,
        realtime: realtime,
      );
      final requests = StreamIterator(api.pinRequests.stream);
      final pins = StreamIterator(synced.watchPinned(chatId));
      addTearDown(synced.dispose);
      addTearDown(realtime.dispose);
      addTearDown(api.pinRequests.close);
      addTearDown(requests.cancel);
      addTearDown(pins.cancel);
      await synced.initialize();
      final history = await repository.watchMessages(chatId).first;
      final first = history[1];
      final second = history[2];

      Future<Completer<List<ChatMessage>>> nextRequest() async {
        expect(await requests.moveNext(), isTrue);
        return requests.current;
      }

      Future<void> expectPins(List<ChatMessage> expected) async {
        expect(await pins.moveNext(), isTrue);
        expect(
          pins.current.map((pin) => pin.id),
          expected.map((pin) => pin.id),
        );
      }

      final initial = expectPins([]);
      (await nextRequest()).complete([]);
      await initial;
      realtime.emit('msg.pinned', first);
      (await nextRequest()).complete([first]);
      await expectPins([first]);

      realtime.emit('msg.pinned', second);
      final beforeUnpin = await nextRequest();
      realtime.emit('msg.unpinned', first);
      await expectPins([]);
      final afterUnpin = await nextRequest();
      beforeUnpin.complete([second, first]);
      afterUnpin.complete([second]);
      await expectPins([second]);

      realtime.emit('msg.pinned', second);
      final beforeDelete = await nextRequest();
      realtime.emit('msg.deleted', second);
      await expectPins([]);
      beforeDelete.complete([second]);
      await expectPins([]);
      expect(
        (await synced.watchMessages(chatId).first).last.deletedAt,
        isNotNull,
      );
    },
  );

  test(
    'newer reaction snapshots survive stale history and shared edits',
    () async {
      const chatId = 'demo-study';
      const messageId = 'study-3';
      final api = _ControlledChatApi()..listResponse.complete([]);
      final realtime = _TestRealtime();
      final synced = LocalFirstChatRepository(
        database: database,
        accountId: () => 'demo-user',
        api: api,
        realtime: realtime,
      );
      addTearDown(realtime.dispose);
      addTearDown(synced.dispose);
      await synced.initialize();

      Stream<ChatMessage> current() => synced
          .watchMessages(chatId)
          .map((items) => items.singleWhere((item) => item.id == messageId));

      const initial = {
        'id': messageId,
        'conversation_id': chatId,
        'seq': 3,
        'sender_id': 'student-2',
        'body': 'Practice set',
        'created_at': '2025-01-02T10:00:00Z',
        'reactions': {'🎉': 1},
        'reaction_version': 2,
        'my_reaction': '🎉',
      };
      realtime.emitPayload('msg.reactions', initial);
      expect(
        (await current().firstWhere((item) => item.reactionVersion == 2))
            .myReaction,
        '🎉',
      );

      final sharedEdit = <String, dynamic>{
        ...initial,
        'body': 'Updated practice set',
        'edited_at': '2025-01-02T11:00:00Z',
        'reactions': {'🎉': 2},
        'reaction_version': 3,
      }..remove('my_reaction');
      realtime.emitPayload('msg.edited', sharedEdit);
      final edited = await current().firstWhere(
        (item) => item.body == 'Updated practice set',
      );
      expect(edited.myReaction, '🎉');
      expect(edited.reactionVersion, 2);

      realtime.emitPayload('msg.reactions', {
        ...sharedEdit,
        'my_reaction': '🎉',
      });
      final latest = await current().firstWhere(
        (item) => item.reactionVersion == 3,
      );
      expect(latest.reactions, {'🎉': 2});

      api.messages = [ChatMessage.fromJson(initial)];
      await synced.loadRecentMessages(chatId);
      final afterHistory = await current().first;
      expect(afterHistory.reactions, {'🎉': 2});
      expect(afterHistory.myReaction, '🎉');
      expect(afterHistory.body, 'Updated practice set');

      realtime.emitPayload('msg.reactions', {
        ...sharedEdit,
        'reaction_version': 4,
        'reactions': {'🎉': 1},
        'my_reaction': null,
      });
      final removed = await current().firstWhere(
        (item) => item.reactionVersion == 4,
      );
      expect(removed.myReaction, isNull);
      expect(removed.reactions, {'🎉': 1});
    },
  );

  test(
    'latest generated preview follows locale before and after sending',
    () async {
      final en = AppLocalizationsEn();
      final fa = AppLocalizationsFa();
      Future<ChatConversation> study() async =>
          (await repository.watchConversations().first).firstWhere(
            (conversation) => conversation.id == 'demo-study',
          );
      expect(chatPreview(fa, await study()), fa.chatDemoStudyThree);

      final sending = repository.sendMessage(
        'demo-study',
        type: 'image',
        attachmentIds: ['local-photo'],
      );
      final optimistic = await repository.watchConversations().firstWhere(
        (chats) => chats.any((chat) => chat.lastMessageType == 'image'),
      );
      expect(chatPreview(fa, optimistic.first), fa.photo);
      await sending;
      expect(chatPreview(en, await study()), en.photo);
      expect(chatPreview(fa, await study()), fa.photo);

      await repository.sendText('demo-study', 'Photo');
      expect(chatPreview(fa, await study()), 'Photo');
      final messages = await repository.watchMessages('demo-study').first;
      await repository.editMessage(messages.last.id, 'یادداشت تازه');
      expect(chatPreview(en, await study()), 'یادداشت تازه');
      await repository.deleteMessage(messages.last.id);
      expect(chatPreview(fa, await study()), fa.photo);
    },
  );

  test(
    'localized search updates when an older translated message is edited',
    () async {
      final fa = AppLocalizationsFa();
      Stream<List<ChatConversation>> search(String query) =>
          repository.watchConversations(
            query: query,
            conversationSearchText: (chat) => [
              chatTitle(fa, chat),
              chatPreview(fa, chat),
            ],
            messageSearchText: (message) => chatMessageBody(fa, message),
          );
      expect(await search('dynamic programming').first, isEmpty);
      expect(await search('%').first, isEmpty);
      final results = StreamIterator(search('پويا'));
      addTearDown(results.cancel);
      expect(await results.moveNext(), isTrue);
      expect(results.current.single.id, 'demo-study');
      await repository.editMessage('study-1', 'نمونه ۱۰۰%');
      expect(await results.moveNext(), isTrue);
      expect(results.current, isEmpty);
      expect((await search('۱۰۰%').first).single.id, 'demo-study');
      await repository.deleteMessage('study-1');
      expect(await search('۱۰۰%').first, isEmpty);
    },
  );

  test('read marker only moves the selected conversation', () async {
    await repository.markRead('demo-study', 3);
    final conversations = await repository.watchConversations().first;
    final study = conversations.firstWhere((item) => item.id == 'demo-study');
    expect(study.lastReadSequence, 3);
    expect(study.unreadCount, 0);
  });

  test('loading older messages expands the visible database window', () async {
    final base = DateTime.now().subtract(const Duration(days: 2));
    await database.batch((batch) {
      batch.insertAll(
        database.messages,
        List.generate(
          120,
          (index) => MessagesCompanion.insert(
            id: 'window-$index',
            conversationId: 'demo-study',
            senderId: 'student-2',
            body: Value('Message $index'),
            status: 'sent',
            createdAt: base
                .add(Duration(minutes: index))
                .millisecondsSinceEpoch,
          ),
        ),
      );
    });

    expect(await repository.watchMessages('demo-study').first, hasLength(100));
    await repository.loadOlderMessages('demo-study');
    expect(await repository.watchMessages('demo-study').first, hasLength(123));
  });

  test('logout cleanup removes account-scoped chat and outbox data', () async {
    final accountCache = DriftAccountCache(database);
    await accountCache.write(
      Account(
        id: 'demo-user',
        phone: '+989121234567',
        role: UserRole.student,
        status: AccountStatus.active,
        createdAt: DateTime.now(),
      ),
    );
    await repository.sendText('demo-study', 'Clear this on logout');
    final message = (await database.select(database.messages).get()).first;
    await database
        .into(database.messageMedia)
        .insert(
          MessageMediaCompanion.insert(
            id: 'media-1',
            messageId: message.id,
            kind: 'image',
          ),
        );
    await database
        .into(database.reactions)
        .insert(
          ReactionsCompanion.insert(
            messageId: message.id,
            userId: 'demo-user',
            emoji: 'like',
          ),
        );
    await database
        .into(database.stickerPacks)
        .insert(StickerPacksCompanion.insert(id: 'pack-1', title: 'Demo'));
    await database
        .into(database.stickers)
        .insert(StickersCompanion.insert(id: 'sticker-1', packId: 'pack-1'));
    await database
        .into(database.savedGifs)
        .insert(
          SavedGifsCompanion.insert(
            id: 'gif-1',
            remoteUrl: 'https://example.test/gif.mp4',
            savedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
    await database
        .into(database.serviceRequests)
        .insert(
          ServiceRequestsCompanion.insert(
            id: 'request-1',
            serviceType: 'transcript',
            status: 'draft',
            payload: '{}',
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );

    await accountCache.clearSessionData();

    expect(await database.select(database.cachedUsers).get(), isEmpty);
    expect(await database.select(database.conversations).get(), isEmpty);
    expect(await database.select(database.messages).get(), isEmpty);
    expect(await database.select(database.outbox).get(), isEmpty);
    expect(await database.select(database.messageMedia).get(), isEmpty);
    expect(await database.select(database.reactions).get(), isEmpty);
    expect(await database.select(database.stickers).get(), isEmpty);
    expect(await database.select(database.stickerPacks).get(), isEmpty);
    expect(await database.select(database.savedGifs).get(), isEmpty);
    expect(await database.select(database.serviceRequests).get(), isEmpty);
  });

  test('archives and unarchives a conversation locally', () async {
    await repository.archiveConversation('demo-study', true);
    var study = (await repository.watchConversations().first).firstWhere(
      (item) => item.id == 'demo-study',
    );
    expect(study.archivedAt, isNotNull);

    await repository.archiveConversation('demo-study', false);
    study = (await repository.watchConversations().first).firstWhere(
      (item) => item.id == 'demo-study',
    );
    expect(study.archivedAt, isNull);
  });

  test('clearing history drops messages, preview and unread count', () async {
    await repository.clearHistory('demo-study');
    expect(await repository.watchMessages('demo-study').first, isEmpty);
    final study = (await repository.watchConversations().first).firstWhere(
      (item) => item.id == 'demo-study',
    );
    expect(study.lastMessageSequence, isNull);
    expect(study.lastMessageBody, isNull);
    expect(study.lastMessageType, isNull);
    expect(study.unreadCount, 0);
  });

  test('deleting a conversation removes it and its messages', () async {
    await repository.deleteConversation('demo-study');
    final conversations = await repository.watchConversations().first;
    expect(conversations.any((item) => item.id == 'demo-study'), isFalse);
    expect(await repository.watchMessages('demo-study').first, isEmpty);
  });
}

class _ControlledChatApi implements ChatApi {
  final sends = StreamController<void Function(int sequence)>();
  final pinRequests = StreamController<Completer<List<ChatMessage>>>();
  var listResponse = Completer<List<ChatConversation>>();
  var messages = <ChatMessage>[];
  int? lastBeforeSequence;

  @override
  Future<List<ChatConversation>> listConversations() => listResponse.future;

  @override
  Future<List<ChatMessage>> listMessages(
    String conversationId, {
    int? beforeSequence,
    int? afterSequence,
    int limit = 50,
  }) async {
    lastBeforeSequence = beforeSequence;
    return messages;
  }

  @override
  Future<List<ChatMessage>> listPinned(String conversationId) {
    final response = Completer<List<ChatMessage>>();
    pinRequests.add(response);
    return response.future;
  }

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String clientMessageId,
    String type = 'text',
    String? body,
    String? replyToId,
    List<String> attachmentIds = const [],
    ChatPoll? poll,
    Map<String, dynamic>? forwardFrom,
    bool silent = false,
  }) {
    final response = Completer<ChatMessage>();
    sends.add(
      (sequence) => response.complete(
        ChatMessage(
          id: 'confirmed-$sequence',
          conversationId: conversationId,
          clientMessageId: clientMessageId,
          senderId: 'demo-user',
          type: type,
          body: body,
          attachmentIds: attachmentIds,
          sequence: sequence,
          createdAt: DateTime.now(),
          delivery: MessageDelivery.sent,
        ),
      ),
    );
    return response.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestRealtime extends RealtimeClient {
  _TestRealtime() : super(MemoryTokenStore());

  final _incoming = StreamController<RealtimeEvent>.broadcast();

  @override
  Stream<RealtimeEvent> get events => _incoming.stream;

  @override
  Future<void> connect() async {}

  void emit(String type, ChatMessage message) => emitPayload(type, {
    'conv': message.conversationId,
    'id': message.id,
    'seq': message.sequence,
  });

  void emitPayload(String type, Map<String, dynamic> data) =>
      _incoming.add(RealtimeEvent(type, data));

  @override
  Future<void> dispose() async {
    await _incoming.close();
    await super.dispose();
  }
}
