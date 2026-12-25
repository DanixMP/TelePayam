import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/chat_backdrop.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class ChatPreview extends StatelessWidget {
  const ChatPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget bubble(String message, {required bool mine}) => Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: ChatBackdrop.bubbleColor(context, mine: mine),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadius.bubble),
            topRight: const Radius.circular(AppRadius.bubble),
            bottomLeft: Radius.circular(
              mine ? AppRadius.bubble : AppRadius.bubbleTail,
            ),
            bottomRight: Radius.circular(
              mine ? AppRadius.bubbleTail : AppRadius.bubble,
            ),
          ),
        ),
        child: Text(
          message,
          style: TextStyle(
            color: ChatBackdrop.bubbleForeground(context, mine: mine),
          ),
        ),
      ),
    );
    return shadcn.Card(
      theme: const shadcn.CardTheme(
        padding: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),
      child: ChatBackdrop(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 16,
            children: [
              bubble(l10n.chatPreviewIncoming, mine: false),
              bubble(l10n.chatPreviewOutgoing, mine: true),
            ],
          ),
        ),
      ),
    );
  }
}
