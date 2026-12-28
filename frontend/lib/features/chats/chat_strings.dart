import 'package:flutter/material.dart' show DateUtils;
import 'package:intl/intl.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/jalali_dates.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

String chatTitle(AppLocalizations l10n, ChatConversation chat) {
  if (chat.isSavedMessages) return l10n.savedMessages;
  return switch (chat.id) {
    'demo-study' => l10n.chatDemoStudy,
    'demo-professor' => l10n.chatDemoProfessor,
    'demo-sara' => l10n.chatDemoSara,
    _ when chat.title.isNotEmpty => chat.title,
    _ => chat.handle ?? chatTypeLabel(l10n, chat.type),
  };
}

String chatTypeLabel(AppLocalizations l10n, ConversationType type) =>
    switch (type) {
      ConversationType.dm => l10n.directMessage,
      ConversationType.group => l10n.group,
      ConversationType.channel => l10n.channel,
    };

/// Same wording steps as Telegram. A [lastSeen] in the first seconds of 1970 is
/// the server's marker for "only an approximate range may be shown".
String chatPresenceLabel(
  AppLocalizations l10n, {
  required bool isOnline,
  required DateTime? lastSeen,
  DateTime? now,
}) {
  if (isOnline) return l10n.online;
  if (lastSeen == null) return l10n.lastSeenUnknown;
  final fa = l10n.localeName.startsWith('fa');
  switch (lastSeen.millisecondsSinceEpoch) {
    case 1000:
      return l10n.lastSeenUnknown; // "recently"
    case 2000:
      return fa ? 'آخرین بازدید در همین هفته' : 'Last seen within a week';
    case 3000:
      return fa ? 'آخرین بازدید در همین ماه' : 'Last seen within a month';
    case 4000:
      return fa ? 'آخرین بازدید خیلی وقت پیش' : 'Last seen a long time ago';
  }
  final seen = lastSeen.toLocal();
  final current = (now ?? DateTime.now()).toLocal();
  final age = current.difference(seen);
  // A small negative age is only clock drift between phone and server.
  if (age.inMinutes < 1) {
    return fa ? 'آخرین بازدید همین حالا' : 'Last seen just now';
  }
  if (age.inMinutes < 60) {
    final minutes = NumberFormat.decimalPattern(
      l10n.localeName,
    ).format(age.inMinutes);
    if (fa) return 'آخرین بازدید $minutes دقیقه پیش';
    return 'Last seen $minutes ${age.inMinutes == 1 ? 'minute' : 'minutes'} ago';
  }
  final time = DateFormat.Hm(l10n.localeName).format(seen);
  if (DateUtils.isSameDay(seen, current)) {
    return fa ? 'آخرین بازدید امروز ساعت $time' : 'Last seen today at $time';
  }
  final yesterday = DateTime(current.year, current.month, current.day - 1);
  if (DateUtils.isSameDay(seen, yesterday)) {
    return fa
        ? 'آخرین بازدید دیروز ساعت $time'
        : 'Last seen yesterday at $time';
  }
  return l10n.lastSeenAt(l10n.jalaliDate(seen));
}

String? chatPreview(AppLocalizations l10n, ChatConversation chat) {
  final type = chat.lastMessageType;
  if (type == 'deleted') return null;
  if (type == null) return chat.lastMessageBody;
  if (type.startsWith('demo:')) {
    return _demoBody(l10n, type.substring(5)) ?? chat.lastMessageBody;
  }
  return localizedMessageType(l10n, type);
}

String? chatMessageBody(AppLocalizations l10n, ChatMessage message) =>
    message.deletedAt != null
    ? null
    : message.editedAt == null
    ? _demoBody(l10n, message.id) ?? message.body
    : message.body;

String chatMessagePreview(AppLocalizations l10n, ChatMessage message) {
  if (message.deletedAt != null) return '';
  final body = chatMessageBody(l10n, message);
  if (body != null && body.isNotEmpty) return body;
  final question = message.poll?.question;
  if (question != null && question.isNotEmpty) return question;
  return localizedMessageType(l10n, message.type);
}

String stickerPackTitle(AppLocalizations l10n, ChatStickerPack pack) =>
    switch (pack.titleKey) {
      'campus_notes' => l10n.chatCampusNotes,
      'my_stickers' => l10n.chatMyStickers,
      _ => pack.title,
    };

String? _demoBody(AppLocalizations l10n, String id) => switch (id) {
  'study-1' => l10n.chatDemoStudyOne,
  'study-2' => l10n.chatDemoStudyTwo,
  'study-3' => l10n.chatDemoStudyThree,
  'prof-1' => l10n.chatDemoProfessorOne,
  'prof-2' => l10n.chatDemoProfessorTwo,
  'sara-preview' => l10n.chatDemoSaraPreview,
  _ => null,
};

/// Shown in place of the composer for people who cannot post in a channel.
String channelReadOnlyNotice(AppLocalizations l10n) =>
    l10n.localeName.startsWith('fa')
    ? 'شما اجازه ارسال پیام در این کانال را ندارید.'
    : 'You do not have permission to send messages in this channel.';
