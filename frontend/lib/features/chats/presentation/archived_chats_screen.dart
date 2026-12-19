import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:university_messenger/features/chats/presentation/chat_list_pane.dart';

/// Dedicated page for archived chats, reached from the inbox's archive row.
class ArchivedChatsScreen extends StatelessWidget {
  const ArchivedChatsScreen({super.key});

  static const path = '/home/archived';

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      body: SafeArea(
        child: ChatListPane(
          archivedOnly: true,
          onSelected: (id) => isWide
              ? context.go('/home/chat/$id', extra: ChatCategory.all.name)
              : context.push('/home/chat/$id'),
        ),
      ),
    );
  }
}
