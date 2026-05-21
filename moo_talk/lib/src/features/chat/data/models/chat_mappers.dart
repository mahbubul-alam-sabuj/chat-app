import '../../domain/entities/message.dart';
import '../../domain/entities/conversation.dart';
import '../../../../common/database/models/local_message.dart';
import '../../../../common/database/models/local_conversation.dart';

extension LocalMessageMapper on LocalMessage {
  Message toDomain() {
    return Message(
      id: remoteId,
      conversationId: conversationId,
      fromUserId: fromUserId,
      content: content,
      createdAt: createdAt,
      status: status,
    );
  }
}

extension MessageMapper on Message {
  LocalMessage toLocal() {
    return LocalMessage()
      ..remoteId = id
      ..conversationId = conversationId
      ..fromUserId = fromUserId
      ..toUserId = toUserId
      ..content = content
      ..createdAt = createdAt
      ..status = status;
  }
}

extension LocalConversationMapper on LocalConversation {
  Conversation toDomain() {
    return Conversation(
      id: remoteId,
      title: title,
      lastMessage: lastMessage,
      unreadCount: unreadCount,
      isGroup: isGroup,
      participants: {},
    );
  }
}

extension ConversationMapper on Conversation {
  LocalConversation toLocal() {
    return LocalConversation()
      ..remoteId = id
      ..title = title
      ..lastMessage = lastMessage
      ..unreadCount = unreadCount
      ..isGroup = isGroup
      ..lastSyncedAt = DateTime.now();
  }
}
