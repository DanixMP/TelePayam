import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:university_messenger/features/chats/presentation/chat_list_pane.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class ChatSearchScreen extends StatelessWidget {
  const ChatSearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: context.l10n.back,
          onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
          icon: const BackButtonIcon(),
        ),
        title: Text(context.l10n.searchChats),
      ),
      body: SafeArea(
        child: ChatListPane(
          searchOnly: true,
          onSelected: (id) => context.go('/home/chat/$id'),
        ),
      ),
    );
  }
}
