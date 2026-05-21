import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nes_ui/nes_ui.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/conversation.dart';
import '../providers/chat_provider.dart';
import '../widgets/message_bubble_widget.dart';

class ConversationPage extends ConsumerStatefulWidget {
  const ConversationPage({super.key, required this.conversation});

  final Conversation conversation;

  @override
  ConsumerState<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends ConsumerState<ConversationPage> {
  final _textController = TextEditingController();
  final _textFocusNode = FocusNode();
  final _scrollController = ScrollController();
  Timer? _typingDebounce;
  bool _isSending = false;
  bool _didScrollToBottomInitial = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(messagesProvider(widget.conversation.id).notifier).markAllRead();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _textController.dispose();
    _textFocusNode.dispose();
    _scrollController.dispose();
    _typingDebounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels <= 100) {
      ref.read(messagesProvider(widget.conversation.id).notifier).loadMore();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _onTextChanged(String value) {
    final wsService = ref.read(wsServiceProvider);
    if (wsService == null) return;
    wsService.send({
      'type': 'typing.start',
      'conversationId': widget.conversation.id,
    });
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(seconds: 3), () {
      wsService.send({
        'type': 'typing.stop',
        'conversationId': widget.conversation.id,
      });
    });
  }

  Future<void> _send() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isSending) return;

    final user = ref.read(authNotifierProvider).value;
    if (user == null) return;

    _textController.clear();
    _typingDebounce?.cancel();
    ref.read(wsServiceProvider)?.send({
      'type': 'typing.stop',
      'conversationId': widget.conversation.id,
    });

    setState(() => _isSending = true);
    try {
      await ref
          .read(messagesProvider(widget.conversation.id).notifier)
          .sendMessage(myUserId: user.id, content: text);
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
        _textFocusNode.requestFocus();
      }
    }
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).value;
    final myUserId = user?.id ?? -1;
    final messagesAsync = ref.watch(messagesProvider(widget.conversation.id));
    final remoteTyping = ref.watch(typingProvider(widget.conversation.id));

    if (!_didScrollToBottomInitial) {
      messagesAsync.whenData((items) {
        if (items.isNotEmpty) {
          _didScrollToBottomInitial = true;
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _scrollToBottom(),
          );
        }
      });
    }

    ref.listen(messagesProvider(widget.conversation.id), (previous, next) {
      next.whenData((msgs) {
        final prevCount = previous?.value?.length ?? 0;
        if (msgs.length > prevCount) {
          final lastMsg = msgs.last;
          final wasAtBottom =
              _scrollController.hasClients &&
              (_scrollController.position.maxScrollExtent -
                      _scrollController.offset <
                  150);

          if (lastMsg.fromUserId == myUserId || wasAtBottom) {
            _scrollToBottom();
          }
        }
      });
    });

    return Scaffold(
      backgroundColor: const Color(0xFF0B1020),
      appBar: AppBar(
        title: Text(widget.conversation.title),

        leading: Center(
          child: NesButton(
            type: NesButtonType.normal,
            onPressed: () => Navigator.of(context).pop(),
            child: NesIcon(iconData: NesIcons.thinArrowLeft),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: messagesAsync.when(
              loading: () =>
                  const Center(child: NesHourglassLoadingIndicator()),
              error: (e, _) => Center(
                child: Text(
                  'Could not load messages: $e',
                  style: const TextStyle(color: Color(0xFFFF4D8D)),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'No messages yet. Say hello!',
                          style: TextStyle(color: Color(0xFFE6EAF2)),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final msg = items[index];
                    final senderName = widget.conversation.isGroup
                        ? widget.conversation.participants[msg.fromUserId]
                        : null;
                    return MessageBubbleWidget(
                      key: ValueKey(
                        '${msg.conversationId}-${msg.fromUserId}-${msg.createdAt.millisecondsSinceEpoch}-${msg.content}',
                      ),
                      message: msg,
                      myUserId: myUserId,
                      senderName: senderName,
                    );
                  },
                );
              },
            ),
          ),

          if (remoteTyping)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E293B),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                      bottomLeft: Radius.circular(4),
                    ),
                  ),
                  child: const Text(
                    'typing...',
                    style: TextStyle(color: Color(0xFF22D3EE), fontSize: 13),
                  ),
                ),
              ),
            ),
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFF151A2E),
              border: Border(top: BorderSide(color: Color(0xFF1E293B))),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      focusNode: _textFocusNode,
                      onChanged: _onTextChanged,
                      onSubmitted: (_) => _send(),
                      style: const TextStyle(color: Color(0xFFE6EAF2)),
                      decoration: InputDecoration(
                        hintText: 'Write a moo...',
                        hintStyle: TextStyle(
                          color: const Color(0xFFE6EAF2).withValues(alpha: 0.4),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF0B1020),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  NesButton(
                    type: NesButtonType.primary,
                    onPressed: _isSending ? null : _send,
                    child: const Icon(
                      Icons.send_rounded,
                      size: 18,
                      color: Color(0xFFE6EAF2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
