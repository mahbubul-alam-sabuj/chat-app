import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nes_ui/nes_ui.dart';

import '../providers/chat_provider.dart';
import '../widgets/chat_tile_widget.dart';
import 'conversation_page.dart';

class ChatListPage extends ConsumerWidget {
  const ChatListPage({super.key, this.useScaffold = true});

  final bool useScaffold;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversations = ref.watch(conversationsProvider);

    final body = conversations.when(
      data: (items) {
        if (items.isEmpty) {
          return const Center(
            child: Text(
              'No conversations yet.\nTap + to start chatting!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFB0B8C8), fontSize: 15),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final conversation = items[index];
            return ChatTileWidget(
              conversation: conversation,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ConversationPage(conversation: conversation),
                  ),
                );
              },
            );
          },
        );
      },
      loading: () => const Center(child: NesHourglassLoadingIndicator()),
      error: (error, stack) => Center(
        child: Text(
          'Could not load conversations: $error',
          style: const TextStyle(color: Color(0xFFFF4D8D)),
          textAlign: TextAlign.center,
        ),
      ),
    );

    if (useScaffold) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chats')),
        body: body,
      );
    }

    return body;
  }
}
