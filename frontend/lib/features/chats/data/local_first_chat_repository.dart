import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart' show DioException;
import 'package:drift/drift.dart';
import 'package:university_messenger/core/network/api_exception.dart';
import 'package:university_messenger/core/network/realtime_client.dart';
import 'package:university_messenger/core/storage/app_database.dart';
import 'package:university_messenger/features/chats/data/chat_api.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/features/chats/domain/chat_repository.dart';

const _searchLetterVariants = {'ي': 'ی', 'ك': 'ک'};

typedef _DeletedRange = ({int first, int last});

class LocalFirstChatRepository implements ChatRepository {
  LocalFirstChatRepository({
    required AppDatabase database,
    required String? Function() accountId,
    ChatApi? api,
    RealtimeClient? realtime,
    bool demoMode = false,
  }) : _database = database,
       _accountId = accountId,
       _api = api,
       _realtime = realtime,
       _demoMode = demoMode;

  final AppDatabase _database;
  final String? Function() _accountId;
  final ChatApi? _api;
  final RealtimeClient? _realtime;
  final bool _demoMode;
  final _typing = StreamController<Map<String, Set<String>>>.broadcast();
  final Map<String, Set<String>> _typingUsers = {};
  final _recording = StreamController<Map<String, Set<String>>>.broadcast();
  final Map<String, Set<String>> _recordingUsers = {};
  final _peerRead = StreamController<Map<String, int>>.broadcast();
  final _pinChanges =
      StreamController<
        ({String? conversationId, String? removedId, bool deleted})
      >.broadcast(sync: true);
  final Map<String, List<String>> _demoPins = {};
  final _uncachedDeletions = <String, DateTime>{};
  final _deletedSequences = <String, List<_DeletedRange>>{};
  late final Future<void> _cachedPreviewDeletions =
      _loadCachedPreviewDeletions();
  final Map<String, int> _peerReadSequences = {};
  final Map<String, ChatConversation> _peerMetadata = {};

  /// Conversations with an archive/pin request in flight. Inbox refreshes and
  /// realtime echoes must not overwrite their optimistic local state.
  final Set<String> _pendingMemberState = {};
  final Map<String, Timer> _typingExpiry = {};
  final Map<String, String> _activityNames = {};
  final Map<String, int> _messageLimits = {};
  final Map<String, void Function()> _messageWindowRefresh = {};
  StreamSubscription<RealtimeEvent>? _realtimeSubscription;
  var _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    if (_demoMode) {
      await _seedDemoData();
      _initialized = true;
      return;
    }
    try {
      _realtimeSubscription = _realtime?.events.listen(_handleRealtimeEvent);
      await _realtime?.connect();
      await refreshConversations();
      await _flushOutbox();
      _initialized = true;
    } catch (_) {
      await _realtimeSubscription?.cancel();
      _realtimeSubscription = null;
      rethrow;
    }
  }

  @override
  Stream<List<ChatConversation>> watchConversations({
    String query = '',
    Iterable<String?> Function(ChatConversation)? conversationSearchText,
    String? Function(ChatMessage)? messageSearchText,
  }) {
    String normalize(String text) {
      var result = text.toLowerCase();
      for (final variant in _searchLetterVariants.entries) {
        result = result.replaceAll(variant.key, variant.value);
      }
      return result;
    }

    final normalized = normalize(query.trim());
    final stream = _watchConversationPreviews();
    if (normalized.isEmpty) return stream;

    final escaped = normalized
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    return stream.asyncMap((conversations) async {
      final matchingMessages =
          await (_database.select(_database.messages)..where((row) {
                Expression<String> body = row.body.lower();
                for (final variant in _searchLetterVariants.entries) {
                  body = FunctionCallExpression('replace', [
                    body,
                    Constant(variant.key),
                    Constant(variant.value),
                  ]);
                }
                final matches = body.like('%$escaped%', escapeChar: r'\');
                final isDemo =
                    row.id.isIn(demoMessageIds) & row.editedAt.isNull();
                return row.deletedAt.isNull() &
                    (messageSearchText == null ? matches : matches | isDemo);
              }))
              .get();
      bool matches(String? text) =>
          text != null && normalize(text).contains(normalized);
      final matchingIds = {
        for (final row in matchingMessages)
          if (messageSearchText == null ||
              !demoMessageIds.contains(row.id) ||
              row.editedAt != null ||
              matches(messageSearchText(_messageFromRow(row))))
            row.conversationId,
      };
      return conversations.where((chat) {
        final text = conversationSearchText?.call(chat) ?? [chat.title];
        return text.any(matches) ||
            matches(chat.handle) ||
            matchingIds.contains(chat.id);
      }).toList();
    });
  }

  Stream<List<ChatConversation>> _watchConversationPreviews() {
    final conversations = _database.conversations;
    final messages = _database.messages;
    final pending = _database.alias(messages, 'pending');
    final latest = _database.alias(messages, 'latest');
    // The outbox supplies a preview until acknowledgement. The confirmed
    // preview can still advance when another message arrives or the list refreshes.
    final latestPending = _database.selectOnly(messages)
      ..addColumns([messages.id])
      ..where(
        messages.conversationId.equalsExp(conversations.id) &
            messages.deletedAt.isNull() &
            messages.sequence.isNull() &
            messages.clientMessageId.isNotNull(),
      )
      ..orderBy([
        OrderingTerm.desc(messages.createdAt),
        OrderingTerm.desc(messages.id),
      ])
      ..limit(1);
    // Keep the latest sequence for sync and read markers, even when the
    // preview needs to fall back to the most recent live message in the cache.
    final latestVisible = _database.selectOnly(messages)
      ..addColumns([messages.id])
      ..where(
        messages.conversationId.equalsExp(conversations.id) &
            messages.sequence.isNotNull() &
            messages.deletedAt.isNull(),
      )
      ..orderBy([OrderingTerm.desc(messages.sequence)])
      ..limit(1);
    final previews =
        _database.select(conversations).join([
          leftOuterJoin(
            pending,
            pending.id.equalsExp(subqueryExpression(latestPending)),
          ),
          leftOuterJoin(
            latest,
            latest.id.equalsExp(subqueryExpression(latestVisible)),
          ),
        ])..orderBy([
          OrderingTerm.asc(conversations.pinnedAt.isNull()),
          OrderingTerm.desc(conversations.pinnedAt),
          OrderingTerm.desc(
            coalesce([pending.createdAt, conversations.updatedAt]),
          ),
        ]);
    return previews.watch().map(
      (rows) => [
        for (final row in rows)
          _conversationFromRow(
            row.readTable(conversations),
            row.readTableOrNull(pending),
            row.readTableOrNull(latest),
          ),
      ],
    );
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    StreamSubscription<List<Message>>? subscription;
    late final StreamController<List<ChatMessage>> controller;

    Future<void> subscribeToWindow() async {
      await subscription?.cancel();
      final limit = _messageLimits.putIfAbsent(conversationId, () => 100);
      subscription =
          (_database.select(_database.messages)
                ..where((row) => row.conversationId.equals(conversationId))
                ..orderBy([(row) => OrderingTerm.desc(row.createdAt)])
                ..limit(limit))
              .watch()
              .listen(
                (rows) =>
                    controller.add(rows.reversed.map(_messageFromRow).toList()),
                onError: controller.addError,
              );
    }

    controller = StreamController<List<ChatMessage>>(
      onListen: () {
        _messageWindowRefresh[conversationId] = () {
          unawaited(subscribeToWindow());
        };
        unawaited(subscribeToWindow());
      },
      onCancel: () async {
        _messageWindowRefresh.remove(conversationId);
        await subscription?.cancel();
      },
    );
    return controller.stream;
  }

  // Each event is a fresh copy: the sets are mutated in place, so handing out
  // the same instance would hide a second person joining.
  @override
  Stream<Set<String>> watchTypingUsers(String conversationId) => _typing.stream
      .map((state) => Set.of(state[conversationId] ?? const <String>{}))
      .startWith(Set.of(_typingUsers[conversationId] ?? const <String>{}));

  @override
  Stream<Set<String>> watchRecordingUsers(String conversationId) => _recording
      .stream
      .map((state) => Set.of(state[conversationId] ?? const <String>{}))
      .startWith(Set.of(_recordingUsers[conversationId] ?? const <String>{}));

  @override
  String? activityName(String userId) => _activityNames[userId];

  @override
  Stream<int> watchPeerReadSequence(String conversationId) => _peerRead.stream
      .map((state) => state[conversationId] ?? 0)
      .startWith(_peerReadSequences[conversationId] ?? 0)
      .distinct();

  @override
  Future<void> refreshConversations() async {
    final api = _api;
    if (api == null) return;
    await _storeConversations(await api.listConversations());
  }

  Future<void> _storeConversations(List<ChatConversation> conversations) async {
    await _cachedPreviewDeletions;
    for (final conversation in conversations) {
      if (conversation.peerId != null) {
        _peerMetadata[conversation.id] = conversation;
      }
    }
    _rememberPeerRead(conversations);
    final deletedTails = <String>{};
    await _database.batch((batch) {
      for (final conversation in conversations) {
        final summary = _pendingMemberState.contains(conversation.id)
            ? _conversationCompanion(conversation).copyWith(
                archivedAt: const Value.absent(),
                pinnedAt: const Value.absent(),
              )
            : _conversationCompanion(conversation);
        final sequence = summary.lastMessageSequence.value;
        final deleted = conversation.lastMessageType == 'deleted';
        final firstDeleted = sequence == null
            ? null
            : (deleted ? sequence : sequence + 1);
        final last = conversation.lastSequence;
        final id = conversation.id;
        final values = !deleted && _isDeletedSequence(id, sequence)
            ? summary.copyWith(
                lastMessageBody: _deletedPreview.lastMessageBody,
                lastMessageType: _deletedPreview.lastMessageType,
              )
            : summary;
        batch.insert(
          _database.conversations,
          values,
          onConflict: DoUpdate<$ConversationsTable, Conversation>.withExcluded(
            (row, incoming) {
              final usePreview = _canUseInboxPreview(
                row,
                conversation,
                sequence,
              );
              Expression<T> preview<T extends Object>(
                Expression<T> cached,
                Expression<T> next,
              ) => CaseWhenExpression(
                cases: [CaseWhen(usePreview, then: next)],
                orElse: cached,
              );

              return RawValuesInsertable({
                ...values.toColumns(true),
                row.lastMessageSequence.name: preview(
                  row.lastMessageSequence,
                  incoming.lastMessageSequence,
                ),
                row.lastMessageBody.name: preview(
                  row.lastMessageBody,
                  incoming.lastMessageBody,
                ),
                row.lastMessageType.name: preview(
                  row.lastMessageType,
                  incoming.lastMessageType,
                ),
                row.lastMessageAt.name: preview(
                  row.lastMessageAt,
                  incoming.lastMessageAt,
                ),
                row.lastMessageEditedAt.name: preview(
                  row.lastMessageEditedAt,
                  incoming.lastMessageEditedAt,
                ),
                row.lastReadSequence.name: FunctionCallExpression('max', [
                  row.lastReadSequence,
                  incoming.lastReadSequence,
                ]),
              });
            },
            where: (row, incoming) =>
                row.lastSequence.isSmallerOrEqual(incoming.lastSequence),
          ),
        );
        if (firstDeleted != null && firstDeleted <= last) {
          // Keep proof of the deleted tail even when a newer preview arrives
          // before an older history request completes.
          _rememberDeletedRange(id, firstDeleted, last);
          deletedTails.add(id);
          batch.update(
            _database.messages,
            _tombstone(DateTime.now()),
            where: (row) =>
                row.conversationId.equals(id) &
                row.deletedAt.isNull() &
                row.sequence.isBetweenValues(firstDeleted, last),
          );
          batch.update(
            _database.conversations,
            _deletedPreview,
            where: (row) =>
                row.id.equals(id) &
                row.lastMessageSequence.isBetweenValues(firstDeleted, last),
          );
        }
      }
    });
    // Archive and pin state is per member and always owned by the server. The
    // upsert above skips rows whose cached sequence is ahead, so sync it here.
    await _database.batch((batch) {
      for (final conversation in conversations) {
        if (_pendingMemberState.contains(conversation.id)) continue;
        batch.update(
          _database.conversations,
          ConversationsCompanion(
            archivedAt: Value(conversation.archivedAt?.millisecondsSinceEpoch),
            pinnedAt: Value(conversation.pinnedAt?.millisecondsSinceEpoch),
          ),
          where: (row) => row.id.equals(conversation.id),
        );
      }
    });
    for (final chat in deletedTails) {
      _notifyPinChange(chat);
    }
  }

  Future<void> _loadCachedPreviewDeletions() async {
    final chats = _database.conversations;
    final rows =
        await (_database.selectOnly(chats)
              ..addColumns([chats.id, chats.lastMessageSequence])
              ..where(chats.lastMessageType.equals('deleted')))
            .get();
    for (final row in rows) {
      // Earlier caches could record a deleted preview without its message row.
      if (row.read(chats.lastMessageSequence) case final sequence?) {
        _rememberDeletedRange(row.read(chats.id)!, sequence, sequence);
      }
    }
  }

  void _rememberDeletedRange(String conversationId, int first, int last) {
    final ranges = _deletedSequences.putIfAbsent(conversationId, () => []);
    ranges.removeWhere((range) {
      if (range.last + 1 < first || range.first - 1 > last) return false;
      first = min(first, range.first);
      last = max(last, range.last);
      return true;
    });
    ranges.add((first: first, last: last));
  }

  bool _isDeletedSequence(String conversationId, int? sequence) =>
      sequence != null &&
      (_deletedSequences[conversationId]?.any(
            (range) => range.first <= sequence && sequence <= range.last,
          ) ??
          false);

  Expression<bool> _canUseInboxPreview(
    $ConversationsTable row,
    ChatConversation incoming,
    int? sequence,
  ) {
    if (sequence == null) return const Constant(false);
    final cached = row.lastMessageSequence;
    if (incoming.lastMessageType == 'deleted') {
      return cached.isNull() | cached.equals(sequence);
    }
    if (sequence == 0) return const Constant(true);
    if (_isDeletedSequence(incoming.id, sequence)) {
      return const Constant(false);
    }
    final usePreview =
        cached.isNotValue(sequence) |
        _canUpdateMessage(
          row.lastMessageType.isNotValue('deleted'),
          row.lastMessageEditedAt,
          incoming.lastMessageEditedAt?.millisecondsSinceEpoch,
          false,
        );
    // An older response may still describe a preview already deleted locally.
    final messages = _database.messages;
    final tombstone = _database.selectOnly(messages)
      ..addColumns([messages.id])
      ..where(
        messages.conversationId.equals(incoming.id) &
            messages.sequence.equals(sequence) &
            messages.deletedAt.isNotNull(),
      );
    return usePreview & notExistsQuery(tombstone);
  }

  void _rememberPeerRead(List<ChatConversation> conversations) {
    var changed = false;
    for (final item in conversations) {
      if (item.peerLastReadSequence > (_peerReadSequences[item.id] ?? 0)) {
        _peerReadSequences[item.id] = item.peerLastReadSequence;
        changed = true;
      }
    }
    if (changed && !_peerRead.isClosed) {
      _peerRead.add(Map.of(_peerReadSequences));
    }
  }

  @override
  Future<String> openDm(String userId) async {
    final api = _api;
    if (api == null) {
      throw const ApiException(
        'messenger_server_required',
        'Messenger server required',
      );
    }
    final item = await api.openDm(userId);
    await _storeConversations([item]);
    return item.id;
  }

  @override
  Future<void> loadRecentMessages(String conversationId) async {
    final api = _api;
    if (api == null) return;
    final conversation = await (_database.select(
      _database.conversations,
    )..where((row) => row.id.equals(conversationId))).getSingleOrNull();
    final messages = await api.listMessages(
      conversationId,
      beforeSequence: (conversation?.lastSequence ?? 0) + 1,
    );
    await _storeMessages(messages);
  }

  @override
  Future<void> loadOlderMessages(String conversationId) async {
    _expandMessageWindow(conversationId);
    final api = _api;
    if (api != null) {
      final oldest =
          await (_database.select(_database.messages)
                ..where(
                  (row) =>
                      row.conversationId.equals(conversationId) &
                      row.sequence.isNotNull(),
                )
                ..orderBy([(row) => OrderingTerm.asc(row.sequence)])
                ..limit(1))
              .getSingleOrNull();
      final sequence = oldest?.sequence;
      if (sequence != null && sequence > 1) {
        await _storeMessages(
          await api.listMessages(conversationId, beforeSequence: sequence),
        );
      }
    }
  }

  void _expandMessageWindow(String conversationId) {
    _messageLimits.update(
      conversationId,
      (value) => value + 50,
      ifAbsent: () => 150,
    );
    _messageWindowRefresh[conversationId]?.call();
  }

  @override
  Future<void> sendText(String conversationId, String body) =>
      sendMessage(conversationId, body: body);

  @override
  Future<void> sendMessage(
    String conversationId, {
    String type = 'text',
    String? body,
    String? replyToId,
    List<String> attachmentIds = const [],
    ChatPoll? poll,
    Map<String, dynamic>? forwardFrom,
    bool silent = false,
  }) async {
    final trimmed = body?.trim();
    if ((trimmed == null || trimmed.isEmpty) &&
        attachmentIds.isEmpty &&
        poll == null) {
      return;
    }
    final clientId = _newClientMessageId();
    final now = DateTime.now();
    final payload = {
      'conversation_id': conversationId,
      'client_msg_id': clientId,
      'type': type,
      'body': trimmed,
      'reply_to_id': replyToId,
      'attachment_ids': attachmentIds,
      'poll': poll?.toJson(),
      'forward_from': forwardFrom,
      'silent': silent,
    };
    await _database.transaction(() async {
      await _database
          .into(_database.messages)
          .insert(
            MessagesCompanion.insert(
              id: 'local:$clientId',
              conversationId: conversationId,
              senderId: _accountId() ?? 'local-user',
              clientMessageId: Value(clientId),
              type: Value(type),
              body: Value(trimmed),
              replyToId: Value(replyToId),
              attachmentIds: Value(jsonEncode(attachmentIds)),
              poll: Value(poll == null ? null : jsonEncode(poll.toJson())),
              forwardFrom: Value(
                forwardFrom == null ? null : jsonEncode(forwardFrom),
              ),
              silent: Value(silent),
              status: MessageDelivery.sending.name,
              createdAt: now.millisecondsSinceEpoch,
            ),
          );
      await _database
          .into(_database.outbox)
          .insert(
            OutboxCompanion.insert(
              clientMessageId: clientId,
              conversationId: conversationId,
              payload: jsonEncode(payload),
              createdAt: now.millisecondsSinceEpoch,
            ),
          );
    });
    if (_demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 420));
      await _markDemoSent(clientId);
    } else {
      await _flushOutbox(clientMessageId: clientId);
    }
  }

  @override
  Future<MediaAttachment> uploadFile({
    required String path,
    required String fileName,
    void Function(int sent, int total)? onProgress,
  }) async {
    final api = _api;
    if (api == null) {
      return MediaAttachment(
        id: 'demo-media-${_newClientMessageId()}',
        kind: 'file',
        mime: 'application/octet-stream',
        size: 0,
        status: 'ready',
        originalName: fileName,
      );
    }
    return api.uploadFile(
      path: path,
      fileName: fileName,
      onProgress: onProgress,
    );
  }

  @override
  Future<void> editMessage(String messageId, String body) async {
    final trimmed = body.trim();
    // Only a media message may be edited down to nothing (caption removed).
    final row = await (_database.select(
      _database.messages,
    )..where((row) => row.id.equals(messageId))).getSingleOrNull();
    if (trimmed.isEmpty &&
        (row == null || _messageFromRow(row).attachmentIds.isEmpty)) {
      return;
    }
    if (_demoMode) {
      if (row != null) {
        await _storeMessages([
          _messageFromRow(
            row,
          ).copyWith(body: trimmed, editedAt: DateTime.now()),
        ]);
      }
      return;
    }
    final updated = await _api!.editMessage(messageId, trimmed);
    await _storeMessages([updated]);
  }

  @override
  Future<void> deleteMessage(String messageId) async {
    if (!_demoMode) await _api!.deleteMessage(messageId);
    await _deleteCachedMessage(messageId);
  }

  @override
  Future<void> addReaction(String messageId, String emoji) async {
    if (_demoMode) {
      await _changeDemoReaction(messageId, emoji);
      return;
    }
    await _storeMessages([await _api!.addReaction(messageId, emoji)]);
  }

  @override
  Future<void> removeReaction(String messageId, String emoji) async {
    if (_demoMode) {
      await _changeDemoReaction(messageId, emoji, remove: true);
      return;
    }
    await _storeMessages([await _api!.removeReaction(messageId, emoji)]);
  }

  Future<void> _changeDemoReaction(
    String messageId,
    String emoji, {
    bool remove = false,
  }) => _database.transaction(() async {
    final message = await (_database.select(
      _database.messages,
    )..where((row) => row.id.equals(messageId))).getSingle();
    final previous = message.myReaction;
    if (message.deletedAt != null || (remove != (previous == emoji))) return;
    final counts = Map<String, int>.from(
      jsonDecode(message.reactionCounts) as Map,
    );
    if (previous != null) {
      final count = counts[previous] ?? 0;
      if (count <= 1) {
        counts.remove(previous);
      } else {
        counts[previous] = count - 1;
      }
    }
    if (!remove) counts[emoji] = (counts[emoji] ?? 0) + 1;
    await (_database.update(
      _database.messages,
    )..where((row) => row.id.equals(messageId))).write(
      MessagesCompanion(
        reactionCounts: Value(jsonEncode(counts)),
        myReaction: Value(remove ? null : emoji),
        reactionVersion: Value((message.reactionVersion ?? 0) + 1),
      ),
    );
  });

  @override
  Future<void> votePoll(String messageId, List<int> optionIndexes) async {
    if (_demoMode) return;
    await _storeMessages([await _api!.votePoll(messageId, optionIndexes)]);
  }

  @override
  Future<void> setPinned(String messageId, bool pinned) async {
    final row = await (_database.select(
      _database.messages,
    )..where((row) => row.id.equals(messageId))).getSingleOrNull();
    if (!_demoMode) await _api!.setPinned(messageId, pinned);
    if (_demoMode) {
      if (row == null || row.deletedAt != null) return;
      final ids = _demoPins.putIfAbsent(row.conversationId, () => []);
      if (!pinned) {
        ids.remove(messageId);
      } else if (!ids.contains(messageId)) {
        ids.insert(0, messageId);
      }
    }
    _notifyPinChange(row?.conversationId, removedId: pinned ? null : messageId);
  }

  @override
  Future<List<ChatMessage>> listPinned(String conversationId) async {
    if (_demoMode) {
      final ids = List.of(_demoPins[conversationId] ?? const <String>[]);
      if (ids.isEmpty) return const [];
      final rows = await (_database.select(
        _database.messages,
      )..where((row) => row.id.isIn(ids) & row.deletedAt.isNull())).get();
      final byId = {for (final row in rows) row.id: _messageFromRow(row)};
      return [for (final id in ids) ?byId[id]];
    }
    final pins = await _api!.listPinned(conversationId);
    if (pins.isEmpty) return pins;
    await _cachedPreviewDeletions;
    final messages = _database.messages;
    final deleted =
        await (_database.selectOnly(messages)
              ..addColumns([messages.id])
              ..where(
                messages.id.isIn(pins.map((pin) => pin.id)) &
                    messages.deletedAt.isNotNull(),
              ))
            .map((row) => row.read(messages.id)!)
            .get();
    final deletedIds = deleted.toSet();
    return [
      for (final pin in pins)
        if (!deletedIds.contains(pin.id) && !_pinIsDeleted(pin)) pin,
    ];
  }

  @override
  Stream<List<ChatMessage>> watchPinned(String conversationId) =>
      Stream.multi((controller) {
        List<ChatMessage>? latest;
        final deletedIds = <String>{};
        var request = 0;

        void publish(List<ChatMessage> pins) {
          latest = pins;
          controller.add(pins);
        }

        Future<void> refresh() async {
          final run = ++request;
          try {
            final pins = await listPinned(conversationId);
            if (run != request) return;
            publish(
              pins
                  .where(
                    (pin) =>
                        !deletedIds.contains(pin.id) && !_pinIsDeleted(pin),
                  )
                  .toList(),
            );
          } catch (error, stackTrace) {
            if (run == request && latest == null) {
              controller.addError(error, stackTrace);
            }
          }
        }

        final subscription = _pinChanges.stream.listen((change) {
          if (change.conversationId != null &&
              change.conversationId != conversationId) {
            return;
          }
          final id = change.removedId;
          if (change.deleted && id != null) deletedIds.add(id);
          if (latest case final pins?) {
            final remaining = pins
                .where((pin) => pin.id != id && !_pinIsDeleted(pin))
                .toList();
            if (remaining.length != pins.length) publish(remaining);
          }
          if (!change.deleted) unawaited(refresh());
        }, onDone: controller.close);
        controller.onCancel = () {
          request++;
          return subscription.cancel();
        };
        unawaited(refresh());
      });

  bool _pinIsDeleted(ChatMessage pin) =>
      pin.deletedAt != null ||
      _uncachedDeletions.containsKey(pin.id) ||
      _isDeletedSequence(pin.conversationId, pin.sequence);

  void _notifyPinChange(
    String? conversationId, {
    String? removedId,
    bool deleted = false,
  }) {
    if (_pinChanges.isClosed) return;
    _pinChanges.add((
      conversationId: conversationId,
      removedId: removedId,
      deleted: deleted,
    ));
  }

  @override
  Future<List<ChatStickerPack>> listStickerPacks() async {
    if (_demoMode) return const [];
    return _api!.listStickerPacks();
  }

  @override
  Future<List<ChatSticker>> listFavoriteStickers() async {
    if (_demoMode) return const [];
    return _api!.listFavoriteStickers();
  }

  @override
  Future<List<ChatSticker>> listRecentStickers() async {
    if (_demoMode) return const [];
    return _api!.listRecentStickers();
  }

  @override
  Future<void> markStickerRecent(String stickerId) async {
    if (!_demoMode) await _api!.markStickerRecent(stickerId);
  }

  @override
  Future<void> addSticker(String mediaId) async {
    if (!_demoMode) await _api!.addSticker(mediaId);
  }

  @override
  Future<GifLibrary> listGifs() async {
    if (_demoMode) return (saved: const <String>[], featured: const <String>[]);
    return _api!.listGifs();
  }

  @override
  Future<void> setGifSaved(String mediaId, bool saved) async {
    if (!_demoMode) await _api!.setGifSaved(mediaId, saved);
  }

  @override
  Future<void> retryMessage(String clientMessageId) async {
    await (_database.update(_database.messages)
          ..where((row) => row.clientMessageId.equals(clientMessageId)))
        .write(const MessagesCompanion(status: Value('sending')));
    await _flushOutbox(clientMessageId: clientMessageId);
  }

  Future<void> _flushOutbox({String? clientMessageId}) async {
    final api = _api;
    if (api == null) return;
    final query = _database.select(_database.outbox);
    if (clientMessageId != null) {
      query.where((row) => row.clientMessageId.equals(clientMessageId));
    }
    final queued = await query.get();
    for (final item in queued) {
      final payload = jsonDecode(item.payload) as Map<String, dynamic>;
      try {
        final pollJson = payload['poll'];
        final message = await api.sendMessage(
          conversationId: item.conversationId,
          clientMessageId: item.clientMessageId,
          type: payload['type']?.toString() ?? 'text',
          body: payload['body']?.toString(),
          replyToId: payload['reply_to_id']?.toString(),
          attachmentIds:
              (payload['attachment_ids'] as List<dynamic>? ?? const [])
                  .map((id) => id.toString())
                  .toList(),
          poll: pollJson is Map
              ? ChatPoll.fromJson(Map<String, dynamic>.from(pollJson))
              : null,
          forwardFrom: payload['forward_from'] is Map
              ? Map<String, dynamic>.from(payload['forward_from'] as Map)
              : null,
          silent: payload['silent'] == true,
        );
        await _replaceOptimisticMessage(item.clientMessageId, message);
      } catch (error) {
        await (_database.update(
              _database.outbox,
            )..where((row) => row.clientMessageId.equals(item.clientMessageId)))
            .write(
              OutboxCompanion(
                attempts: Value(item.attempts + 1),
                lastError: Value(error.toString()),
              ),
            );
        await (_database.update(_database.messages)
              ..where((row) => row.id.equals('local:${item.clientMessageId}')))
            .write(const MessagesCompanion(status: Value('failed')));
      }
    }
  }

  @override
  Future<void> markRead(String conversationId, int sequence) async {
    final advanced = await _advanceReadMarker(conversationId, sequence);
    if (_demoMode || advanced == 0) return;
    _realtime?.sendRead(conversationId, sequence);
    try {
      await _api?.markRead(conversationId, sequence);
    } catch (_) {
      // Keep the local unread count even if the network update fails.
    }
  }

  Future<int> _advanceReadMarker(String conversationId, int sequence) =>
      (_database.update(_database.conversations)..where(
            (row) =>
                row.id.equals(conversationId) &
                row.lastReadSequence.isSmallerThanValue(sequence),
          ))
          .write(ConversationsCompanion(lastReadSequence: Value(sequence)));

  @override
  void setTyping(String conversationId, bool typing) {
    if (!_demoMode) _realtime?.sendTyping(conversationId, typing);
  }

  @override
  void setRecording(String conversationId, bool recording) {
    if (!_demoMode) _realtime?.sendRecording(conversationId, recording);
  }

  Future<void> _handleRealtimeEvent(RealtimeEvent event) async {
    if (event.type == 'connected') {
      final conversations = await _database
          .select(_database.conversations)
          .get();
      _realtime?.sync({
        for (final item in conversations) item.id: item.lastSequence,
      });
      await refreshConversations();
      _notifyPinChange(null);
      await _flushOutbox();
      return;
    }
    if (event.type == 'conv.member_state' && event.data is Map) {
      final data = event.data as Map;
      final id = data['conversation_id']?.toString();
      if (id != null && !_pendingMemberState.contains(id)) {
        int? millis(Object? raw) => raw is String
            ? DateTime.tryParse(raw)?.millisecondsSinceEpoch
            : null;
        await _setMemberState(
          id,
          archivedAt: Value(millis(data['archived_at'])),
          pinnedAt: Value(millis(data['pinned_at'])),
        );
      }
      return;
    }
    if (event.type == 'conv.deleted' && event.data is Map) {
      final id = (event.data as Map)['conversation_id']?.toString();
      if (id != null) await _removeLocalConversation(id);
      return;
    }
    if (event.type == 'msg.new' && event.data is Map) {
      final message = ChatMessage.fromJson(
        Map<String, dynamic>.from(event.data! as Map),
      );
      if (_api != null &&
          await (_database.select(_database.conversations)
                    ..where((row) => row.id.equals(message.conversationId)))
                  .getSingleOrNull() ==
              null) {
        final chat = await _api.conversation(message.conversationId);
        await _storeConversations([chat]);
      }
      _clearActivity(message.conversationId, message.senderId);
      await _storeMessages([message]);
      return;
    }
    if ((event.type == 'msg.edited' ||
            event.type == 'msg.reactions' ||
            event.type == 'poll.updated') &&
        event.data is Map) {
      await _storeMessages([
        ChatMessage.fromJson(Map<String, dynamic>.from(event.data! as Map)),
      ]);
      return;
    }
    if (event.type == 'msg.deleted' && event.data is Map) {
      final data = Map<String, dynamic>.from(event.data! as Map);
      final id = data['id']?.toString();
      if (id != null) {
        if (data['conversation_id'] != null) {
          await _storeMessages([ChatMessage.fromJson(data)]);
        } else {
          await _deleteCachedMessage(
            id,
            conversationId: data['conv'] as String?,
            sequence: (data['seq'] as num?)?.toInt(),
          );
        }
      }
      return;
    }
    if ((event.type == 'msg.pinned' || event.type == 'msg.unpinned') &&
        event.data is Map) {
      final data = event.data! as Map;
      final conversationId = data['conv']?.toString();
      if (conversationId != null) {
        _notifyPinChange(
          conversationId,
          removedId: event.type == 'msg.unpinned'
              ? data['id']?.toString()
              : null,
        );
      }
      return;
    }
    if (event.type == 'sync.result' && event.data is List) {
      await _storeMessages(
        (event.data! as List)
            .cast<Map>()
            .map(
              (json) => ChatMessage.fromJson(Map<String, dynamic>.from(json)),
            )
            .toList(),
      );
      return;
    }
    if (event.type == 'read.update' && event.data is Map) {
      final data = Map<String, dynamic>.from(event.data! as Map);
      if (data['user']?.toString() == _accountId()) {
        await _advanceReadMarker(
          data['conv'].toString(),
          (data['seq'] as num).toInt(),
        );
      } else {
        final conversationId = data['conv']?.toString();
        final sequence = (data['seq'] as num?)?.toInt();
        if (conversationId != null &&
            sequence != null &&
            sequence > (_peerReadSequences[conversationId] ?? 0)) {
          _peerReadSequences[conversationId] = sequence;
          _peerRead.add(Map.of(_peerReadSequences));
        }
      }
      return;
    }
    if (event.type == 'typing' && event.data is Map) {
      final data = Map<String, dynamic>.from(event.data! as Map);
      final conversationId = data['conv'].toString();
      final userId = data['user'].toString();
      if (userId == _accountId()) return;
      final typing = _typingUsers.putIfAbsent(conversationId, () => <String>{});
      final recording = _recordingUsers.putIfAbsent(
        conversationId,
        () => <String>{},
      );
      void publish() {
        _typing.add(Map.of(_typingUsers));
        _recording.add(Map.of(_recordingUsers));
      }

      final name = data['name']?.toString();
      if (name != null && name.isNotEmpty) _activityNames[userId] = name;
      final key = '$conversationId:$userId';
      _typingExpiry[key]?.cancel();
      if (data['action'] == 'stopped') {
        typing.remove(userId);
        recording.remove(userId);
      } else {
        // Heartbeats keep the person's place in the list.
        final isRecording = data['action'] == 'recording';
        (isRecording ? typing : recording).remove(userId);
        (isRecording ? recording : typing).add(userId);
        _typingExpiry[key] = Timer(const Duration(seconds: 6), () {
          typing.remove(userId);
          recording.remove(userId);
          publish();
        });
      }
      publish();
    }
  }

  void _clearActivity(String conversationId, String userId) {
    _typingExpiry['$conversationId:$userId']?.cancel();
    if (_typingUsers[conversationId]?.remove(userId) ?? false) {
      _typing.add(Map.of(_typingUsers));
    }
    if (_recordingUsers[conversationId]?.remove(userId) ?? false) {
      _recording.add(Map.of(_recordingUsers));
    }
  }

  Future<void> _storeMessages(List<ChatMessage> messages) async {
    if (messages.isEmpty) return;
    await _cachedPreviewDeletions;
    await _database.batch((batch) {
      for (final message in messages) {
        _storeMessage(batch, message);
      }
    });
    for (final message in messages) {
      _uncachedDeletions.remove(message.id);
      if (message.deletedAt != null) {
        _notifyPinChange(
          message.conversationId,
          removedId: message.id,
          deleted: true,
        );
      }
    }
  }

  void _storeMessage(Batch batch, ChatMessage incoming) {
    final deletedAt =
        _uncachedDeletions[incoming.id] ??
        (_isDeletedSequence(incoming.conversationId, incoming.sequence)
            ? DateTime.now()
            : null);
    final message = deletedAt != null && incoming.deletedAt == null
        ? incoming.copyWith(deletedAt: deletedAt)
        : incoming;
    final values = _messageCompanion(message);
    batch.insert(
      _database.messages,
      values,
      onConflict: DoUpdate<$MessagesTable, Message>(
        (_) => values.copyWith(
          reactionCounts: const Value.absent(),
          myReaction: const Value.absent(),
          reactionVersion: const Value.absent(),
        ),
        where: (row) => _canUpdateMessage(
          row.deletedAt.isNull(),
          row.editedAt,
          message.editedAt?.millisecondsSinceEpoch,
          message.deletedAt != null,
        ),
      ),
    );
    // Reactions have their own ordering, independent of edits and delivery.
    final version = message.reactionVersion;
    batch.update(
      _database.messages,
      MessagesCompanion(
        reactionCounts: values.reactionCounts,
        myReaction: values.myReaction,
        reactionVersion: values.reactionVersion,
      ),
      where: (row) =>
          row.id.equals(message.id) &
          row.deletedAt.isNull() &
          (version == null
              ? row.reactionVersion.isNull()
              : row.reactionVersion.isNull() |
                    row.reactionVersion.isSmallerThanValue(version)),
    );
    _storeMessagePreview(batch, message);
  }

  void _storeMessagePreview(Batch batch, ChatMessage message) {
    final sequence = message.sequence;
    if (sequence == null) return;
    final timestamp = message.createdAt.millisecondsSinceEpoch;
    final editedAt = message.editedAt?.millisecondsSinceEpoch;
    final deleted = message.deletedAt != null;
    final messages = _database.messages;
    final live = _database.selectOnly(messages)
      ..addColumns([messages.id])
      ..where(messages.id.equals(message.id) & messages.deletedAt.isNull());
    batch.update(
      _database.conversations,
      ConversationsCompanion(
        lastMessageSequence: Value(sequence),
        lastMessageBody: Value(deleted ? null : message.body),
        lastMessageType: Value(message.generatedPreviewType),
        lastMessageSenderId: Value(message.senderId),
        lastMessageSenderName: const Value(null),
        lastMessageAt: Value(timestamp),
        lastMessageEditedAt: Value(editedAt),
      ),
      where: (row) =>
          row.id.equals(message.conversationId) &
          (deleted
              ? row.lastMessageSequence.equals(sequence)
              : existsQuery(live) &
                    (row.lastMessageSequence.isNull() |
                        row.lastMessageSequence.isSmallerThanValue(sequence) |
                        (row.lastMessageSequence.equals(sequence) &
                            _canUpdateMessage(
                              row.lastMessageType.isNotValue('deleted'),
                              row.lastMessageEditedAt,
                              editedAt,
                              false,
                            )))),
    );
    batch.update(
      _database.conversations,
      ConversationsCompanion(
        updatedAt: Value(timestamp),
        lastSequence: Value(sequence),
      ),
      where: (row) =>
          row.id.equals(message.conversationId) &
          row.lastSequence.isSmallerThanValue(sequence),
    );
  }

  MessagesCompanion _tombstone(DateTime at) => MessagesCompanion(
    body: const Value(null),
    deletedAt: Value(at.millisecondsSinceEpoch),
  );

  static const _deletedPreview = ConversationsCompanion(
    lastMessageBody: Value(null),
    lastMessageType: Value('deleted'),
    lastMessageSenderId: Value(null),
    lastMessageSenderName: Value(null),
  );

  Expression<bool> _canUpdateMessage(
    Expression<bool> cachedIsLive,
    Expression<int> cachedEdit,
    int? editedAt,
    bool deleted,
  ) {
    if (deleted) return const Constant(true);
    final unedited = cachedEdit.isNull();
    return cachedIsLive &
        (editedAt == null
            ? unedited
            : unedited | cachedEdit.isSmallerOrEqualValue(editedAt));
  }

  Future<void> _deleteCachedMessage(
    String id, {
    String? conversationId,
    int? sequence,
  }) async {
    final deletedAt = DateTime.now();
    // A deletion can outrun an in-flight history page for an uncached message.
    _uncachedDeletions[id] = deletedAt;
    if (conversationId != null && sequence != null) {
      _rememberDeletedRange(conversationId, sequence, sequence);
    }
    final cached = await _database.transaction(() async {
      final row = await (_database.select(
        _database.messages,
      )..where((row) => row.id.equals(id))).getSingleOrNull();
      if (row == null) {
        if (conversationId != null && sequence != null) {
          await (_database.update(_database.conversations)..where(
                (chat) =>
                    chat.id.equals(conversationId) &
                    chat.lastMessageSequence.equals(sequence),
              ))
              .write(_deletedPreview);
        }
      } else if (row.deletedAt == null) {
        await (_database.update(
          _database.messages,
        )..where((row) => row.id.equals(id))).write(_tombstone(deletedAt));
        await _database.batch(
          (batch) => _storeMessagePreview(
            batch,
            _messageFromRow(row).copyWith(deletedAt: deletedAt),
          ),
        );
      }
      return row;
    });
    final chat = cached?.conversationId ?? conversationId;
    if (cached != null) _uncachedDeletions.remove(id);
    if (chat != null) _demoPins[chat]?.remove(id);
    _notifyPinChange(chat, removedId: id, deleted: true);
  }

  Future<void> _replaceOptimisticMessage(
    String clientMessageId,
    ChatMessage message,
  ) async {
    await _cachedPreviewDeletions;
    await _database.batch((batch) {
      batch.deleteWhere(
        _database.messages,
        (row) => row.id.equals('local:$clientMessageId'),
      );
      _storeMessage(batch, message);
      batch.deleteWhere(
        _database.outbox,
        (row) => row.clientMessageId.equals(clientMessageId),
      );
    });
  }

  Future<void> _markDemoSent(
    String clientMessageId,
  ) => _database.transaction(() async {
    final local = await (_database.select(
      _database.messages,
    )..where((row) => row.clientMessageId.equals(clientMessageId))).getSingle();
    final conversation = await (_database.select(
      _database.conversations,
    )..where((row) => row.id.equals(local.conversationId))).getSingle();
    final sequence = conversation.lastSequence + 1;
    await (_database.update(
      _database.messages,
    )..where((row) => row.id.equals(local.id))).write(
      MessagesCompanion(sequence: Value(sequence), status: const Value('sent')),
    );
    await (_database.delete(
      _database.outbox,
    )..where((row) => row.clientMessageId.equals(clientMessageId))).go();
    await _database.batch(
      (batch) => _storeMessagePreview(
        batch,
        _messageFromRow(local).copyWith(sequence: sequence),
      ),
    );
  });

  ConversationsCompanion _conversationCompanion(ChatConversation item) =>
      ConversationsCompanion.insert(
        id: item.id,
        type: item.type.name,
        title: Value(item.title),
        isSavedMessages: Value(item.isSavedMessages),
        handle: Value(item.handle),
        avatarId: Value(item.avatarId),
        lastMessageSequence: Value(
          item.lastMessageSequence ??
              (item.lastMessageAt != null ||
                      item.lastMessageBody != null ||
                      item.lastMessageType != null
                  ? item.lastSequence
                  : null),
        ),
        lastMessageBody: Value(
          item.lastMessageType == 'deleted' ? null : item.lastMessageBody,
        ),
        lastMessageType: Value(item.lastMessageType),
        lastMessageSenderId: Value(item.lastMessageSenderId),
        lastMessageSenderName: Value(item.lastMessageSenderName),
        lastMessageAt: Value(item.lastMessageAt?.millisecondsSinceEpoch),
        lastMessageEditedAt: Value(
          item.lastMessageEditedAt?.millisecondsSinceEpoch,
        ),
        description: Value(item.description),
        visibility: Value(item.visibility),
        ownerId: item.ownerId,
        myRole: Value(item.myRole),
        memberCount: Value(item.memberCount),
        lastSequence: Value(item.lastSequence),
        lastReadSequence: Value(item.lastReadSequence),
        isProfessorChannel: Value(item.isProfessorChannel),
        underReview: Value(item.underReview),
        archivedAt: Value(item.archivedAt?.millisecondsSinceEpoch),
        pinnedAt: Value(item.pinnedAt?.millisecondsSinceEpoch),
        updatedAt: item.updatedAt.millisecondsSinceEpoch,
      );

  ChatConversation _conversationFromRow(
    Conversation row,
    Message? pendingRow,
    Message? latestRow,
  ) {
    final storedSequence = row.lastMessageSequence ?? 0;
    final hasLivePreview =
        storedSequence > 0 && row.lastMessageType != 'deleted';
    final useLatest =
        latestRow != null &&
        (!hasLivePreview ||
            latestRow.sequence! > storedSequence ||
            (latestRow.sequence == storedSequence &&
                latestRow.editedAt != null &&
                latestRow.editedAt! > (row.lastMessageEditedAt ?? 0)));
    final local = pendingRow ?? (useLatest ? latestRow : null);
    final preview = local == null ? null : _messageFromRow(local);
    final useServerPreview = preview == null && hasLivePreview;
    return ChatConversation(
      id: row.id,
      type: ConversationType.values.firstWhere(
        (type) => type.name == row.type,
        orElse: () => ConversationType.dm,
      ),
      title: row.title ?? '',
      isSavedMessages: row.isSavedMessages,
      handle: row.handle,
      avatarId: row.avatarId,
      peerId: _peerMetadata[row.id]?.peerId,
      peerIsOnline: _peerMetadata[row.id]?.peerIsOnline ?? false,
      peerLastSeen: _peerMetadata[row.id]?.peerLastSeen,
      description: row.description,
      visibility: row.visibility,
      ownerId: row.ownerId,
      myRole: row.myRole,
      memberCount: row.memberCount,
      lastSequence: row.lastSequence,
      lastReadSequence: row.lastReadSequence,
      lastMessageSequence: useServerPreview
          ? row.lastMessageSequence
          : preview?.sequence,
      lastMessageBody: useServerPreview ? row.lastMessageBody : preview?.body,
      lastMessageType: useServerPreview
          ? row.lastMessageType
          : preview?.generatedPreviewType,
      lastMessageSenderId: useServerPreview
          ? row.lastMessageSenderId
          : preview?.senderId,
      lastMessageSenderName:
          useServerPreview || row.lastMessageSenderId == preview?.senderId
          ? row.lastMessageSenderName
          : null,
      lastMessageAt: useServerPreview && row.lastMessageAt != null
          ? DateTime.fromMillisecondsSinceEpoch(row.lastMessageAt!)
          : preview?.createdAt,
      lastMessageEditedAt: useServerPreview && row.lastMessageEditedAt != null
          ? DateTime.fromMillisecondsSinceEpoch(row.lastMessageEditedAt!)
          : preview?.editedAt,
      isProfessorChannel: row.isProfessorChannel,
      underReview: row.underReview,
      archivedAt: row.archivedAt != null
          ? DateTime.fromMillisecondsSinceEpoch(row.archivedAt!)
          : null,
      pinnedAt: row.pinnedAt != null
          ? DateTime.fromMillisecondsSinceEpoch(row.pinnedAt!)
          : null,
      updatedAt:
          (pendingRow == null ? null : preview?.createdAt) ??
          DateTime.fromMillisecondsSinceEpoch(row.updatedAt),
    );
  }

  MessagesCompanion _messageCompanion(ChatMessage item) =>
      MessagesCompanion.insert(
        id: item.id,
        conversationId: item.conversationId,
        senderId: item.senderId,
        sequence: Value(item.sequence),
        clientMessageId: Value(item.clientMessageId),
        type: Value(item.type),
        body: Value(item.deletedAt == null ? item.body : null),
        status: item.delivery.name,
        replyToId: Value(item.replyToId),
        entities: Value(jsonEncode(item.entities)),
        forwardFrom: Value(
          item.forwardFrom == null ? null : jsonEncode(item.forwardFrom),
        ),
        attachmentIds: Value(jsonEncode(item.attachmentIds)),
        reactionCounts: Value(jsonEncode(item.reactions)),
        myReaction: Value(item.myReaction),
        reactionVersion: Value(item.reactionVersion),
        poll: Value(item.poll == null ? null : jsonEncode(item.poll!.toJson())),
        silent: Value(item.silent),
        editedAt: Value(item.editedAt?.millisecondsSinceEpoch),
        deletedAt: Value(item.deletedAt?.millisecondsSinceEpoch),
        createdAt: item.createdAt.millisecondsSinceEpoch,
      );

  ChatMessage _messageFromRow(Message row) => ChatMessage(
    id: row.id,
    conversationId: row.conversationId,
    sequence: row.sequence,
    senderId: row.senderId,
    clientMessageId: row.clientMessageId,
    type: row.type,
    body: row.body,
    replyToId: row.replyToId,
    entities: (jsonDecode(row.entities) as List)
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(),
    forwardFrom: row.forwardFrom == null
        ? null
        : Map<String, dynamic>.from(jsonDecode(row.forwardFrom!) as Map),
    attachmentIds: (jsonDecode(row.attachmentIds) as List)
        .map((item) => item.toString())
        .toList(),
    reactions: Map<String, dynamic>.from(
      jsonDecode(row.reactionCounts) as Map,
    ).map((key, value) => MapEntry(key, (value as num).toInt())),
    myReaction: row.myReaction,
    reactionVersion: row.reactionVersion,
    poll: row.poll == null
        ? null
        : ChatPoll.fromJson(
            Map<String, dynamic>.from(jsonDecode(row.poll!) as Map),
          ),
    silent: row.silent,
    editedAt: row.editedAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(row.editedAt!),
    deletedAt: row.deletedAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(row.deletedAt!),
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
    delivery: MessageDelivery.values.firstWhere(
      (status) => status.name == row.status,
      orElse: () => MessageDelivery.sent,
    ),
  );

  Future<void> _seedDemoData() async {
    if (await _database
        .select(_database.conversations)
        .get()
        .then((rows) => rows.isNotEmpty)) {
      return;
    }
    final now = DateTime.now();
    final conversations = [
      ChatConversation(
        id: 'demo-study',
        type: ConversationType.group,
        title: 'Study Group · Algorithms',
        ownerId: 'student-2',
        memberCount: 18,
        lastSequence: 3,
        lastReadSequence: 2,
        lastMessageBody: 'I uploaded the practice set.',
        lastMessageType: 'demo:study-3',
        lastMessageAt: now.subtract(const Duration(minutes: 8)),
        updatedAt: now.subtract(const Duration(minutes: 8)),
      ),
      ChatConversation(
        id: 'demo-professor',
        type: ConversationType.channel,
        title: 'Professor Rahimi · Data Structures',
        ownerId: 'professor-1',
        memberCount: 246,
        lastSequence: 2,
        lastReadSequence: 2,
        lastMessageBody: 'Office hours moved to 14:30.',
        lastMessageType: 'demo:prof-2',
        lastMessageAt: now.subtract(const Duration(hours: 1)),
        isProfessorChannel: true,
        updatedAt: now.subtract(const Duration(hours: 1)),
      ),
      ChatConversation(
        id: 'demo-sara',
        type: ConversationType.dm,
        title: 'Sara Ahmadi',
        handle: 'sara.ahmadi',
        ownerId: 'demo-user',
        memberCount: 2,
        lastSequence: 2,
        lastReadSequence: 2,
        lastMessageBody: 'See you at the library.',
        lastMessageType: 'demo:sara-preview',
        lastMessageAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
    await _database.batch((batch) {
      batch.insertAll(
        _database.conversations,
        conversations.map(_conversationCompanion).toList(),
      );
    });
    await _storeMessages([
      ChatMessage(
        id: 'study-1',
        conversationId: 'demo-study',
        sequence: 1,
        senderId: 'student-2',
        type: 'text',
        body: 'Does anyone want to review dynamic programming today?',
        createdAt: now.subtract(const Duration(minutes: 23)),
        delivery: MessageDelivery.sent,
      ),
      ChatMessage(
        id: 'study-2',
        conversationId: 'demo-study',
        sequence: 2,
        senderId: _accountId() ?? 'demo-user',
        type: 'text',
        body: 'Yes, after the 2 PM lecture works for me.',
        createdAt: now.subtract(const Duration(minutes: 16)),
        delivery: MessageDelivery.sent,
      ),
      ChatMessage(
        id: 'study-3',
        conversationId: 'demo-study',
        sequence: 3,
        senderId: 'student-3',
        type: 'text',
        body: 'I uploaded the practice set.',
        createdAt: now.subtract(const Duration(minutes: 8)),
        delivery: MessageDelivery.sent,
      ),
      ChatMessage(
        id: 'prof-1',
        conversationId: 'demo-professor',
        sequence: 1,
        senderId: 'professor-1',
        type: 'text',
        body: 'The week six slides are now available.',
        createdAt: now.subtract(const Duration(hours: 3)),
        delivery: MessageDelivery.sent,
      ),
      ChatMessage(
        id: 'prof-2',
        conversationId: 'demo-professor',
        sequence: 2,
        senderId: 'professor-1',
        type: 'text',
        body: 'Office hours moved to 14:30.',
        createdAt: now.subtract(const Duration(hours: 1)),
        delivery: MessageDelivery.sent,
      ),
    ]);
  }

  String _newClientMessageId() {
    final random = Random.secure();
    final suffix = List.generate(
      8,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    return '${DateTime.now().microsecondsSinceEpoch}-$suffix';
  }

  Future<void> _setMemberState(
    String conversationId, {
    Value<int?> archivedAt = const Value.absent(),
    Value<int?> pinnedAt = const Value.absent(),
  }) =>
      (_database.update(
        _database.conversations,
      )..where((row) => row.id.equals(conversationId))).write(
        ConversationsCompanion(archivedAt: archivedAt, pinnedAt: pinnedAt),
      );

  /// Applies a per-member change locally first, so the list reacts at once,
  /// then confirms it with the server and rolls back if that fails.
  Future<void> _changeMemberState(
    String conversationId, {
    required Value<int?> archivedAt,
    required Value<int?> pinnedAt,
    required Future<void> Function(ChatApi api) request,
  }) async {
    final previous = await (_database.select(
      _database.conversations,
    )..where((row) => row.id.equals(conversationId))).getSingleOrNull();
    if (previous == null) return;
    final configured = _api;
    final client = configured == null || _demoMode ? null : configured;
    if (client != null) _pendingMemberState.add(conversationId);
    await _setMemberState(
      conversationId,
      archivedAt: archivedAt,
      pinnedAt: pinnedAt,
    );
    if (client == null) return;
    try {
      try {
        await request(client);
      } on DioException catch (error) {
        // The server already holds the requested state (another device got
        // there first); that is success, and the refresh below reconciles.
        final code = ApiException.fromDio(error).code;
        if (code != 'already_archived' && code != 'not_archived') rethrow;
      }
    } catch (_) {
      await _setMemberState(
        conversationId,
        archivedAt: Value(previous.archivedAt),
        pinnedAt: Value(previous.pinnedAt),
      );
      rethrow;
    } finally {
      _pendingMemberState.remove(conversationId);
    }
    try {
      await refreshConversations();
    } catch (_) {
      // The change succeeded; the next refresh or reconnect will reconcile.
    }
  }

  @override
  Future<void> archiveConversation(
    String conversationId,
    bool archive,
  ) => _changeMemberState(
    conversationId,
    archivedAt: Value(archive ? DateTime.now().millisecondsSinceEpoch : null),
    // Archiving leaves the pinned block, matching the server.
    pinnedAt: archive ? const Value<int?>(null) : const Value<int?>.absent(),
    request: (api) => api.archiveConversation(conversationId, archive),
  );

  @override
  Future<void> pinConversation(String conversationId, bool pin) =>
      _changeMemberState(
        conversationId,
        archivedAt: const Value<int?>.absent(),
        pinnedAt: Value<int?>(
          pin ? DateTime.now().millisecondsSinceEpoch : null,
        ),
        request: (api) => api.pinConversation(conversationId, pin),
      );

  Future<void> _removeLocalConversation(String conversationId) async {
    await (_database.delete(
      _database.conversations,
    )..where((row) => row.id.equals(conversationId))).go();
    await (_database.delete(
      _database.messages,
    )..where((row) => row.conversationId.equals(conversationId))).go();
    await (_database.delete(
      _database.outbox,
    )..where((row) => row.conversationId.equals(conversationId))).go();
    _peerMetadata.remove(conversationId);
    _peerReadSequences.remove(conversationId);
    _pendingMemberState.remove(conversationId);
  }

  @override
  Future<void> clearHistory(String conversationId) async {
    final api = _api;
    if (api != null && !_demoMode) {
      await api.clearHistory(conversationId);
    }
    await (_database.delete(
      _database.messages,
    )..where((row) => row.conversationId.equals(conversationId))).go();
    final existing = await (_database.select(
      _database.conversations,
    )..where((row) => row.id.equals(conversationId))).getSingleOrNull();
    await (_database.update(
      _database.conversations,
    )..where((row) => row.id.equals(conversationId))).write(
      ConversationsCompanion(
        lastMessageSequence: const Value(null),
        lastMessageBody: const Value(null),
        lastMessageType: const Value(null),
        lastMessageAt: const Value(null),
        lastMessageEditedAt: const Value(null),
        lastReadSequence: Value(existing?.lastSequence ?? 0),
      ),
    );
    _peerReadSequences.remove(conversationId);
    if (api != null && !_demoMode) await refreshConversations();
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    final api = _api;
    if (api != null && !_demoMode) {
      await api.deleteConversation(conversationId);
    }
    await _removeLocalConversation(conversationId);
  }

  @override
  Future<void> leaveConversation(String conversationId) async {
    final api = _api;
    if (api != null && !_demoMode) {
      await api.leaveConversation(conversationId);
    }
    await _removeLocalConversation(conversationId);
  }

  @override
  Future<void> dispose() async {
    await _realtimeSubscription?.cancel();
    for (final timer in _typingExpiry.values) {
      timer.cancel();
    }
    await _typing.close();
    await _recording.close();
    await _peerRead.close();
    await _pinChanges.close();
  }
}

extension<T> on Stream<T> {
  Stream<T> startWith(T value) async* {
    yield value;
    yield* this;
  }
}
