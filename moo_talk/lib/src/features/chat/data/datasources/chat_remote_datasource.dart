import 'package:dio/dio.dart';

import '../../domain/entities/chat_user.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';

class ChatRemoteDataSource {
  final Dio dio;

  ChatRemoteDataSource(this.dio);

  Future<List<Conversation>> fetchConversations() async {
    final response = await dio.get('/conversations');
    if (response.statusCode == 200) {
      final items = (response.data as List<dynamic>?) ?? <dynamic>[];
      return items
          .map((json) => Conversation.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  Future<List<Message>> fetchMessages(
    int conversationId, {
    int? afterMessageId,
    int? beforeMessageId,
    int limit = 50,
  }) async {
    final queryParams = {'conversationId': conversationId, 'limit': limit};
    if (afterMessageId != null && afterMessageId > 0) {
      queryParams['lastMessageId'] = afterMessageId;
    }
    if (beforeMessageId != null && beforeMessageId > 0) {
      queryParams['beforeMessageId'] = beforeMessageId;
    }

    final response = await dio.get(
      '/messages/sync',
      queryParameters: queryParams,
    );
    if (response.statusCode == 200) {
      var data = response.data;
      if (data is Map && data.containsKey('messages')) {
        data = data['messages'];
      }

      final List<dynamic> items;
      if (data is List) {
        items = data;
      } else if (data is Map && data.containsKey('messages')) {
        items = data['messages'] as List<dynamic>;
      } else if (data is Map && data.containsKey('items')) {
        items = data['items'] as List<dynamic>;
      } else {
        items = [];
      }
      return items
          .map((json) => Message.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  Future<List<ChatUser>> fetchUsers() async {
    final response = await dio.get('/auth/users');
    final items = (response.data as List<dynamic>?) ?? <dynamic>[];
    return items
        .map((json) => ChatUser.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<Conversation> createConversation({
    required List<int> participantIds,
    String? name,
  }) async {
    final response = await dio.post(
      '/conversations',
      data: {'participantIds': participantIds, 'name': name},
    );
    return Conversation.fromJson(response.data as Map<String, dynamic>);
  }

  Future<Message> sendMessage({
    required int conversationId,
    required String requestId,
    required String content,
    required DateTime createdAt,
  }) async {
    final response = await dio.post(
      '/messages',
      data: {
        'requestId': requestId,
        'conversationId': conversationId,
        'content': content,
        'createdAt': createdAt.toUtc().toIso8601String(),
      },
    );
    final data = response.data as Map<String, dynamic>;
    final msgData = (data['message'] as Map<String, dynamic>?) ?? data;
    return Message.fromJson(msgData);
  }

  Future<void> markMessagesRead(List<int> messageIds) async {
    if (messageIds.isEmpty) return;
    await dio.post('/messages/read', data: {'messageIds': messageIds});
  }
}
