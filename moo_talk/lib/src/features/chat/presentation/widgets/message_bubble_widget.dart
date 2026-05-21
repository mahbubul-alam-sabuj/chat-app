import 'package:flutter/material.dart';

import '../../domain/entities/message.dart';

class MessageBubbleWidget extends StatelessWidget {
  const MessageBubbleWidget({
    super.key,
    required this.message,
    required this.myUserId,
    this.senderName,
  });

  final Message message;
  final int myUserId;

  final String? senderName;

  @override
  Widget build(BuildContext context) {
    final isMe = message.fromUserId == myUserId;
    final alignment = isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bubbleColor = isMe
        ? const Color(0xFF8B5CF6)
        : const Color(0xFF1E293B);
    const textColor = Color(0xFFE6EAF2);
    final isSending = message.status == 'sending';
    final isFailed = message.status == 'failed';
    final isRead = message.status == 'READ';
    final displayDate = message.createdAt.toLocal();
    final hour = displayDate.hour == 0
        ? 12
        : displayDate.hour > 12
        ? displayDate.hour - 12
        : displayDate.hour;
    final amPm = displayDate.hour >= 12 ? 'PM' : 'AM';
    final timeText =
        '${hour.toString().padLeft(2, '0')}:${displayDate.minute.toString().padLeft(2, '0')} $amPm';
    final statusText = isMe
        ? isSending
              ? 'Sending'
              : isFailed
              ? 'Failed to send'
              : isRead
              ? 'Read'
              : 'Sent'
        : null;
    final statusColor = isRead
        ? const Color(0xFF22D3EE)
        : (isFailed ? const Color(0xFFFF4D8D) : const Color(0xFF8B5CF6));

    return Opacity(
      opacity: isSending ? 0.6 : 1.0,
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          if (!isMe && senderName != null)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 3),
              child: Text(
                senderName!,
                style: const TextStyle(
                  color: Color(0xFF22D3EE),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(isMe ? 18 : 4),
                bottomRight: Radius.circular(isMe ? 4 : 18),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message.content, style: const TextStyle(color: textColor)),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timeText,
                      style: TextStyle(
                        color: const Color(0xFFE6EAF2).withOpacity(0.7),
                        fontSize: 10,
                      ),
                    ),
                    if (statusText != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
