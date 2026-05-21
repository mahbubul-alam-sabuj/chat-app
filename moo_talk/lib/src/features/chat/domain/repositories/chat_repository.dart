import '../entities/chat_user.dart';
import '../entities/conversation.dart';
import '../entities/message.dart';

abstract class ChatRepository {
  Future<List<Conversation>> fetchConversations({bool forceRefresh = false});
  Stream<List<Conversation>> watchConversations();
  Future<void> updateConversationPreview({
    required int conversationId,
    required String lastMessage,
    required DateTime lastSyncedAt,
    bool incrementUnread = false,
  });

  Future<List<Message>> fetchMessages(
    int conversationId, {
    int? afterMessageId,
    int? beforeMessageId,
  });
  Stream<List<Message>> watchMessages(int conversationId);

  Future<List<ChatUser>> fetchUsers();
  Future<Conversation> createConversation({
    required List<int> participantIds,
    String? name,
  });
  Future<Message> sendMessage({
    required int conversationId,
    required int fromUserId,
    required String requestId,
    required String content,
    required DateTime createdAt,
  });
  Future<void> markMessagesRead(List<int> messageIds);
}
