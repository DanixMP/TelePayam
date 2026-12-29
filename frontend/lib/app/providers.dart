import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/core/config/app_config.dart';
import 'package:university_messenger/core/media/audio_player.dart';
import 'package:university_messenger/core/media/media_client.dart';
import 'package:university_messenger/core/network/api_client.dart';
import 'package:university_messenger/core/network/realtime_client.dart';
import 'package:university_messenger/core/storage/app_database.dart';
import 'package:university_messenger/core/storage/chat_background_store.dart';
import 'package:university_messenger/core/storage/media_cache.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/data/api_auth_repository.dart';
import 'package:university_messenger/features/auth/data/demo_auth_repository.dart';
import 'package:university_messenger/features/auth/domain/auth_repository.dart';
import 'package:university_messenger/features/auth/presentation/auth_controller.dart';
import 'package:university_messenger/features/chats/chat_strings.dart';
import 'package:university_messenger/features/chats/data/chat_api.dart';
import 'package:university_messenger/features/chats/data/local_first_chat_repository.dart';
import 'package:university_messenger/features/chats/data/upload_queue.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/features/chats/domain/chat_repository.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';

final settingsControllerProvider = ChangeNotifierProvider<SettingsController>(
  (ref) => SettingsController(store: SecureAppSettingsStore()),
);

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(tokenStore: ref.watch(tokenStoreProvider)),
);

final mediaCacheProvider = Provider<MediaCache>(
  (ref) => MediaCache(ref.watch(appDatabaseProvider)),
);

final mediaClientProvider = Provider<MediaClient>(
  (ref) =>
      MediaClient(ref.watch(apiClientProvider), ref.watch(mediaCacheProvider)),
);

final chatBackgroundStoreProvider = Provider<ChatBackgroundStore>(
  (ref) => ChatBackgroundStore(ref.watch(mediaCacheProvider)),
);

final customChatBackgroundProvider = FutureProvider.autoDispose<Uint8List?>(
  (ref) => ref.watch(chatBackgroundStoreProvider).readCustom(),
);

final audioPlayerProvider = ChangeNotifierProvider<AudioPlayerController>((ref) {
  final controller = AudioPlayerController(ref.watch(mediaClientProvider));
  StreamSubscription<RealtimeEvent>? events;
  // Listening, not watching: a new socket must not recreate the player.
  ref.listen<RealtimeClient>(realtimeClientProvider, (_, client) {
    unawaited(events?.cancel());
    events = client.events.listen((event) {
      final data = event.data;
      if (event.type == 'media.listened' && data is Map) {
        controller.markHeard(data['media'].toString());
      }
    });
  }, fireImmediately: true);
  ref.onDispose(() => unawaited(events?.cancel()));
  return controller;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (AppConfig.demoMode) return DemoAuthRepository();
  return ApiAuthRepository(ref.watch(apiClientProvider));
});

final authControllerProvider = ChangeNotifierProvider<AuthController>((ref) {
  return AuthController(
    repository: ref.watch(authRepositoryProvider),
    tokenStore: ref.watch(tokenStoreProvider),
    accountCache: ref.watch(accountCacheProvider),
  );
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final accountCacheProvider = Provider<AccountCache>(
  (ref) => DriftAccountCache(ref.watch(appDatabaseProvider)),
);

final realtimeClientProvider = Provider<RealtimeClient>((ref) {
  ref.watch(authControllerProvider.select((auth) => auth.state.account?.id));
  final client = RealtimeClient(ref.watch(tokenStoreProvider));
  ref.onDispose(client.dispose);
  return client;
});

final presenceProvider =
    StateNotifierProvider<PresenceController, Map<String, PresenceStatus>>(
      (ref) => PresenceController(ref.watch(realtimeClientProvider)),
    );

class PresenceStatus {
  const PresenceStatus({required this.isOnline, this.lastSeen});

  final bool isOnline;
  final DateTime? lastSeen;
}

class PresenceController extends StateNotifier<Map<String, PresenceStatus>> {
  PresenceController(RealtimeClient client) : super(const {}) {
    _subscription = client.events.listen(_handleEvent);
  }

  late final StreamSubscription<RealtimeEvent> _subscription;

  void _handleEvent(RealtimeEvent event) {
    final data = event.data;
    if (data is! Map) return;
    if (event.type == 'presence.update') {
      final userId = data['user']?.toString();
      if (userId == null || userId.isEmpty) return;
      state = {
        ...state,
        userId: PresenceStatus(
          isOnline: data['is_online'] == true,
          lastSeen: DateTime.tryParse(data['last_seen']?.toString() ?? ''),
        ),
      };
    } else if (event.type == 'presence.snapshot') {
      final users = data['users'];
      if (users is! List) return;
      final updated = <String, PresenceStatus>{};
      for (final item in users) {
        if (item is! Map) continue;
        final userId = item['id']?.toString();
        if (userId == null || userId.isEmpty) continue;
        updated[userId] = PresenceStatus(
          isOnline: item['is_online'] == true,
          lastSeen: DateTime.tryParse(item['last_seen']?.toString() ?? ''),
        );
      }
      state = updated;
    }
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

final chatRepositoryProvider = Provider.autoDispose<ChatRepository>((ref) {
  ref.watch(authControllerProvider.select((auth) => auth.state.account?.id));
  final repository = LocalFirstChatRepository(
    database: ref.watch(appDatabaseProvider),
    accountId: () => ref.read(authControllerProvider).state.account?.id,
    api: AppConfig.demoMode ? null : ChatApi(ref.watch(apiClientProvider)),
    realtime: AppConfig.demoMode ? null : ref.watch(realtimeClientProvider),
    demoMode: AppConfig.demoMode,
  );
  ref.onDispose(repository.dispose);
  return repository;
});

/// Rebuilt, cancelling its uploads, when the account changes. Kept alive while
/// anything is still uploading.
final uploadQueueProvider = ChangeNotifierProvider.autoDispose<UploadQueue>((
  ref,
) {
  final repository = ref.watch(chatRepositoryProvider);
  KeepAliveLink? link;
  return UploadQueue(
    send: (job) => repository.sendMessage(
      job.chatId,
      type: job.type,
      body: job.caption.isEmpty ? null : job.caption,
      replyToId: job.replyToId,
      attachmentIds: job.mediaIds,
    ),
    onBusyChanged: (busy) {
      if (busy) {
        link ??= ref.keepAlive();
      } else {
        link?.close();
        link = null;
      }
    },
  );
});

final chatInitializationProvider = FutureProvider.autoDispose<void>(
  (ref) => ref.watch(chatRepositoryProvider).initialize(),
);

final chatSearchProvider = StateProvider.autoDispose<String>((ref) => '');

final conversationsProvider =
    StreamProvider.autoDispose<List<ChatConversation>>(
      (ref) => ref.watch(chatRepositoryProvider).watchConversations(),
    );

final chatSearchResultsProvider =
    StreamProvider.autoDispose<List<ChatConversation>>((ref) {
      final query = ref.watch(chatSearchProvider);
      final locale = ref.watch(
        settingsControllerProvider.select((settings) => settings.locale),
      );
      final l10n = lookupAppLocalizations(locale);
      return ref
          .watch(chatRepositoryProvider)
          .watchConversations(
            query: query,
            conversationSearchText: (chat) => [
              chatTitle(l10n, chat),
              chatPreview(l10n, chat),
            ],
            messageSearchText: (message) => chatMessageBody(l10n, message),
          );
    });

final messagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>(
      (ref, conversationId) =>
          ref.watch(chatRepositoryProvider).watchMessages(conversationId),
    );

final pinnedMessagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>(
      (ref, conversationId) =>
          ref.watch(chatRepositoryProvider).watchPinned(conversationId),
    );

final typingUsersProvider = StreamProvider.autoDispose
    .family<Set<String>, String>(
      (ref, conversationId) =>
          ref.watch(chatRepositoryProvider).watchTypingUsers(conversationId),
    );

final recordingUsersProvider = StreamProvider.autoDispose
    .family<Set<String>, String>(
      (ref, conversationId) =>
          ref.watch(chatRepositoryProvider).watchRecordingUsers(conversationId),
    );

final peerReadSequenceProvider = StreamProvider.autoDispose.family<int, String>(
  (ref, conversationId) =>
      ref.watch(chatRepositoryProvider).watchPeerReadSequence(conversationId),
);
