import 'dart:convert';

enum ConversationType { dm, group, channel }

enum MessageDelivery { sending, sent, failed }

const demoMessageIds = ['study-1', 'study-2', 'study-3', 'prof-1', 'prof-2'];

class MediaAttachment {
  const MediaAttachment({
    required this.id,
    required this.kind,
    required this.mime,
    required this.size,
    required this.status,
    this.originalName,
    this.width,
    this.height,
    this.duration,
  });

  factory MediaAttachment.fromJson(Map<String, dynamic> json) =>
      MediaAttachment(
        id: json['id'].toString(),
        kind: json['kind']?.toString() ?? 'file',
        mime: json['mime']?.toString() ?? 'application/octet-stream',
        size: (json['size'] as num?)?.toInt() ?? 0,
        status: json['status']?.toString() ?? 'ready',
        originalName: json['original_name']?.toString(),
        width: (json['width'] as num?)?.toInt(),
        height: (json['height'] as num?)?.toInt(),
        duration: (json['duration'] as num?)?.toDouble(),
      );

  final String id;
  final String kind;
  final String mime;
  final int size;
  final String status;
  final String? originalName;
  final int? width;
  final int? height;
  final double? duration;
}

class ChatSticker {
  const ChatSticker({
    required this.id,
    required this.mediaId,
    required this.position,
    this.emoji,
  });

  factory ChatSticker.fromJson(Map<String, dynamic> json) => ChatSticker(
    id: json['id'].toString(),
    mediaId: json['media_id'].toString(),
    emoji: json['emoji']?.toString(),
    position: (json['position'] as num?)?.toInt() ?? 0,
  );

  final String id;
  final String mediaId;
  final String? emoji;
  final int position;
}

class ChatStickerPack {
  const ChatStickerPack({
    required this.id,
    required this.handle,
    required this.title,
    required this.kind,
    required this.stickers,
    required this.isOfficial,
    this.titleKey,
  });

  factory ChatStickerPack.fromJson(Map<String, dynamic> json) =>
      ChatStickerPack(
        id: json['id'].toString(),
        handle: json['handle']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        titleKey: json['title_key'] as String?,
        kind: json['kind']?.toString() ?? 'static',
        isOfficial: json['is_official'] == true,
        stickers: (json['stickers'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (item) => ChatSticker.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList(growable: false),
      );

  final String id;
  final String handle;
  final String title;
  final String? titleKey;
  final String kind;
  final bool isOfficial;
  final List<ChatSticker> stickers;
}

class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.type,
    required this.title,
    required this.ownerId,
    required this.memberCount,
    required this.lastSequence,
    required this.lastReadSequence,
    required this.updatedAt,
    this.peerLastReadSequence = 0,
    this.handle,
    this.avatarId,
    this.peerId,
    this.peerIsOnline = false,
    this.peerLastSeen,
    this.description,
    this.visibility = 'private',
    this.myRole,
    this.lastMessageBody,
    this.lastMessageType,
    this.lastMessageAt,
    this.lastMessageEditedAt,
    this.isSavedMessages = false,
    this.isProfessorChannel = false,
    this.underReview = false,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    final type = ConversationType.values.firstWhere(
      (value) => value.name == json['type'],
      orElse: () => ConversationType.dm,
    );
    final title = json['title']?.toString() ?? '';
    final memberCount = (json['member_count'] as num?)?.toInt() ?? 0;
    return ChatConversation(
      id: json['id'].toString(),
      type: type,
      title: title,
      handle: json['handle']?.toString(),
      avatarId: json['avatar_id'] as String?,
      peerId: json['peer_id']?.toString(),
      peerIsOnline: json['peer_is_online'] == true,
      peerLastSeen: _serverTime(json['peer_last_seen']),
      lastMessageBody: json['last_message_body'] as String?,
      lastMessageType: json['last_message_type'] as String?,
      lastMessageAt: _serverTime(json['last_message_at']),
      lastMessageEditedAt: _serverTime(json['last_message_edited_at']),
      description: json['description']?.toString(),
      visibility: json['visibility']?.toString() ?? 'private',
      ownerId: json['owner_id'].toString(),
      myRole: json['my_role']?.toString(),
      memberCount: memberCount,
      isSavedMessages:
          json['is_saved_messages'] as bool? ??
          (type == ConversationType.dm &&
              memberCount == 1 &&
              title == 'Saved messages'),
      lastSequence: (json['last_seq'] as num?)?.toInt() ?? 0,
      lastReadSequence: (json['last_read_seq'] as num?)?.toInt() ?? 0,
      peerLastReadSequence: (json['peer_last_read_seq'] as num?)?.toInt() ?? 0,
      isProfessorChannel: json['is_professor_channel'] == true,
      underReview: json['under_review'] == true,
      updatedAt:
          _serverTime(json['updated_at'] ?? json['created_at']) ??
          DateTime.now(),
    );
  }

  final String id;
  final ConversationType type;
  final String title;
  final String? handle;
  final String? avatarId;
  final String? peerId;
  final bool peerIsOnline;
  final DateTime? peerLastSeen;
  final String? description;
  final String visibility;
  final String ownerId;
  final String? myRole;
  final int memberCount;
  final int lastSequence;
  final int lastReadSequence;
  final int peerLastReadSequence;
  final String? lastMessageBody;
  final String? lastMessageType;
  final DateTime? lastMessageAt;
  final DateTime? lastMessageEditedAt;
  final bool isSavedMessages;
  final bool isProfessorChannel;
  final bool underReview;
  final DateTime updatedAt;

  int get unreadCount => (lastSequence - lastReadSequence).clamp(0, 999);

  ChatConversation copyWith({DateTime? updatedAt}) => ChatConversation(
    id: id,
    type: type,
    title: title,
    ownerId: ownerId,
    memberCount: memberCount,
    lastSequence: lastSequence,
    lastReadSequence: lastReadSequence,
    peerLastReadSequence: peerLastReadSequence,
    updatedAt: updatedAt ?? this.updatedAt,
    handle: handle,
    avatarId: avatarId,
    peerId: peerId,
    peerIsOnline: peerIsOnline,
    peerLastSeen: peerLastSeen,
    description: description,
    visibility: visibility,
    myRole: myRole,
    lastMessageBody: lastMessageBody,
    lastMessageType: lastMessageType,
    lastMessageAt: lastMessageAt,
    lastMessageEditedAt: lastMessageEditedAt,
    isSavedMessages: isSavedMessages,
    isProfessorChannel: isProfessorChannel,
    underReview: underReview,
  );
}

class ChatPoll {
  const ChatPoll({
    required this.question,
    required this.options,
    required this.voteCounts,
    this.multipleChoice = false,
    this.closedAt,
  });

  factory ChatPoll.fromJson(Map<String, dynamic> json) => ChatPoll(
    question: json['question']?.toString() ?? '',
    options: (json['options'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toList(growable: false),
    voteCounts: (json['vote_counts'] as List<dynamic>? ?? const [])
        .map((item) => (item as num?)?.toInt() ?? 0)
        .toList(growable: false),
    multipleChoice: json['multiple_choice'] == true,
    closedAt: DateTime.tryParse(json['closed_at']?.toString() ?? ''),
  );

  final String question;
  final List<String> options;
  final List<int> voteCounts;
  final bool multipleChoice;
  final DateTime? closedAt;

  Map<String, dynamic> toJson() => {
    'question': question,
    'options': options,
    'vote_counts': voteCounts,
    'multiple_choice': multipleChoice,
    'closed_at': closedAt?.toIso8601String(),
  };
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.type,
    required this.createdAt,
    required this.delivery,
    this.sequence,
    this.clientMessageId,
    this.body,
    this.replyToId,
    this.entities = const [],
    this.forwardFrom,
    this.attachmentIds = const [],
    this.reactions = const {},
    this.reactionUsers = const {},
    this.poll,
    this.silent = false,
    this.editedAt,
    this.deletedAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'].toString(),
    conversationId: json['conversation_id'].toString(),
    sequence: (json['seq'] as num?)?.toInt(),
    senderId: json['sender_id'].toString(),
    clientMessageId: json['client_msg_id']?.toString(),
    type: json['type']?.toString() ?? 'text',
    body: json['body']?.toString(),
    replyToId: json['reply_to_id']?.toString(),
    entities: (json['entities'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false),
    forwardFrom: json['forward_from'] is Map
        ? Map<String, dynamic>.from(json['forward_from'] as Map)
        : null,
    attachmentIds: (json['attachment_ids'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toList(growable: false),
    reactions: (json['reactions'] as Map? ?? const {}).map(
      (key, value) => MapEntry(key.toString(), (value as num?)?.toInt() ?? 0),
    ),
    reactionUsers: (json['reaction_users'] as Map? ?? const {}).map(
      (key, value) => MapEntry(
        key.toString(),
        (value as List? ?? const []).map((id) => id.toString()).toList(),
      ),
    ),
    poll: json['poll'] is Map
        ? ChatPoll.fromJson(Map<String, dynamic>.from(json['poll'] as Map))
        : null,
    silent: json['silent'] == true,
    editedAt: _serverTime(json['edited_at']),
    deletedAt: _serverTime(json['deleted_at']),
    createdAt: _serverTime(json['created_at']) ?? DateTime.now(),
    delivery: MessageDelivery.sent,
  );

  final String id;
  final String conversationId;
  final int? sequence;
  final String senderId;
  final String? clientMessageId;
  final String type;
  final String? body;
  final String? replyToId;
  final List<Map<String, dynamic>> entities;
  final Map<String, dynamic>? forwardFrom;
  final List<String> attachmentIds;
  final Map<String, int> reactions;

  /// emoji -> ids of the people who chose it. Empty for very popular messages.
  final Map<String, List<String>> reactionUsers;
  final ChatPoll? poll;
  final bool silent;
  final DateTime? editedAt;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final MessageDelivery delivery;

  bool isMine(String? accountId) => senderId == accountId;

  /// The emoji [accountId] reacted with, or null (also null when the server
  /// did not send the reactor list).
  String? myReaction(String? accountId) {
    if (accountId == null) return null;
    for (final entry in reactionUsers.entries) {
      if (entry.value.contains(accountId)) return entry.key;
    }
    return null;
  }

  String? get generatedPreviewType {
    if (deletedAt != null) return 'deleted';
    if (editedAt == null && demoMessageIds.contains(id)) return 'demo:$id';
    return body == null || body!.isEmpty ? type : null;
  }

  ChatMessage copyWith({
    int? sequence,
    String? body,
    Map<String, int>? reactions,
    Map<String, List<String>>? reactionUsers,
    ChatPoll? poll,
    DateTime? editedAt,
    DateTime? deletedAt,
    MessageDelivery? delivery,
  }) => ChatMessage(
    id: id,
    conversationId: conversationId,
    senderId: senderId,
    type: type,
    createdAt: createdAt,
    delivery: delivery ?? this.delivery,
    sequence: sequence ?? this.sequence,
    clientMessageId: clientMessageId,
    body: body ?? this.body,
    replyToId: replyToId,
    entities: entities,
    forwardFrom: forwardFrom,
    attachmentIds: attachmentIds,
    reactions: reactions ?? this.reactions,
    reactionUsers: reactionUsers ?? this.reactionUsers,
    poll: poll ?? this.poll,
    silent: silent,
    editedAt: editedAt ?? this.editedAt,
    deletedAt: deletedAt ?? this.deletedAt,
  );
}

DateTime? _serverTime(Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  return DateTime.tryParse(
    RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(raw) ? raw : '${raw}Z',
  )?.toLocal();
}

/// The local database keeps reactions in one text column. It used to hold a
/// flat `{emoji: count}` map; it now holds `{"v": 2, "counts": ..., "users": ...}`
/// so the "which one is mine" information survives restarts. Old rows still load.
String encodeReactions(
  Map<String, int> counts,
  Map<String, List<String>> users,
) => jsonEncode({'v': 2, 'counts': counts, 'users': users});

({Map<String, int> counts, Map<String, List<String>> users}) decodeReactions(
  String raw,
) {
  final decoded = jsonDecode(raw);
  if (decoded is! Map) return (counts: const {}, users: const {});
  if (decoded['v'] == 2) {
    final counts = Map<String, dynamic>.from(decoded['counts'] as Map? ?? {});
    final users = Map<String, dynamic>.from(decoded['users'] as Map? ?? {});
    return (
      counts: counts.map((k, v) => MapEntry(k, (v as num).toInt())),
      users: users.map(
        (k, v) => MapEntry(k, (v as List).map((id) => id.toString()).toList()),
      ),
    );
  }
  return (
    counts: Map<String, dynamic>.from(
      decoded,
    ).map((k, v) => MapEntry(k, (v as num).toInt())),
    users: const {},
  );
}
