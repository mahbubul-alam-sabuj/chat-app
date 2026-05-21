import 'package:isar/isar.dart';
import '../../domain/entities/chat_user.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_remote_datasource.dart';
import '../../../../common/database/models/local_conversation.dart';
import '../../../../common/database/models/local_message.dart';
import '../models/chat_mappers.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ChatRemoteDataSource remoteDataSource;
  final Isar isar;

  ChatRepositoryImpl({required this.remoteDataSource, required this.isar});

  @override
  Future<List<Conversation>> fetchConversations({
    bool forceRefresh = false,
  }) async {
    final localConvs = await isar
        .collection<LocalConversation>()
        .where()
        .sortByLastSyncedAtDesc()
        .findAll();
    final localResult = localConvs.map((e) => e.toDomain()).toList();

    if (localResult.isNotEmpty && !forceRefresh) {
      _syncConversations();
      return localResult;
    }

    try {
      final remoteList = await remoteDataSource.fetchConversations();

      await isar.writeTxn(() async {
        for (final conv in remoteList) {
          await isar.collection<LocalConversation>().put(conv.toLocal());
        }
      });

      return remoteList;
    } catch (e) {
      return localResult;
    }
  }

  Future<void> _syncConversations() async {
    try {
      final remoteList = await remoteDataSource.fetchConversations();
      if (remoteList.isEmpty) return;

      await isar.writeTxn(() async {
        for (final conv in remoteList) {
          await isar.collection<LocalConversation>().put(conv.toLocal());
        }
      });
    } catch (_) {}
  }

  @override
  Stream<List<Conversation>> watchConversations() {
    return isar
        .collection<LocalConversation>()
        .where()
        .sortByLastSyncedAtDesc()
        .watch(fireImmediately: true)
        .map((list) => list.map((e) => e.toDomain()).toList());
  }

  @override
  Future<void> updateConversationPreview({
    required int conversationId,
    required String lastMessage,
    required DateTime lastSyncedAt,
    bool incrementUnread = false,
  }) async {
    await isar.writeTxn(() async {
      final conv = await isar
          .collection<LocalConversation>()
          .filter()
          .remoteIdEqualTo(conversationId)
          .findFirst();
      if (conv != null) {
        conv.lastMessage = lastMessage;
        conv.lastSyncedAt = lastSyncedAt;
        if (incrementUnread) {
          conv.unreadCount += 1;
        }
        await isar.collection<LocalConversation>().put(conv);
      }
    });

    final localExists = await isar
        .collection<LocalConversation>()
        .filter()
        .remoteIdEqualTo(conversationId)
        .findFirst();
    if (localExists == null) {
      await fetchConversations();
    }
  }

  @override
  Future<List<Message>> fetchMessages(
    int conversationId, {
    int? afterMessageId,
    int? beforeMessageId,
  }) async {
    try {
      int? effectiveAfterId = afterMessageId;
      if (effectiveAfterId == null && beforeMessageId == null) {
        final lastLocalMessage = await isar
            .collection<LocalMessage>()
            .filter()
            .conversationIdEqualTo(conversationId)
            .remoteIdGreaterThan(0)
            .sortByCreatedAtDesc()
            .findFirst();
        effectiveAfterId = lastLocalMessage?.remoteId;
      }

      final remoteMessages = await remoteDataSource.fetchMessages(
        conversationId,
        afterMessageId: effectiveAfterId,
        beforeMessageId: beforeMessageId,
      );

      if (remoteMessages.isNotEmpty) {
        await isar.writeTxn(() async {
          for (final msg in remoteMessages) {
            await isar.collection<LocalMessage>().put(msg.toLocal());
          }
        });

        final lastMessage = remoteMessages.last;
        await updateConversationPreview(
          conversationId: conversationId,
          lastMessage: lastMessage.content,
          lastSyncedAt: lastMessage.createdAt,
        );
      }

      final allLocalMessages = await isar
          .collection<LocalMessage>()
          .filter()
          .conversationIdEqualTo(conversationId)
          .sortByCreatedAt()
          .findAll();

      print(
        'Conversation $conversationId: Found ${allLocalMessages.length} messages in Isar',
      );

      return allLocalMessages.map((e) => e.toDomain()).toList();
    } catch (e) {
      print('Error in fetchMessages for $conversationId: $e');

      final allLocalMessages = await isar
          .collection<LocalMessage>()
          .filter()
          .conversationIdEqualTo(conversationId)
          .sortByCreatedAt()
          .findAll();
      return allLocalMessages.map((e) => e.toDomain()).toList();
    }
  }

  @override
  Stream<List<Message>> watchMessages(int conversationId) {
    return isar
        .collection<LocalMessage>()
        .filter()
        .conversationIdEqualTo(conversationId)
        .sortByCreatedAt()
        .watch(fireImmediately: true)
        .map((list) {
          print('Watch firing: ${list.length} messages for $conversationId');
          return list.map((e) => e.toDomain()).toList();
        });
  }

  @override
  Future<List<ChatUser>> fetchUsers() {
    return remoteDataSource.fetchUsers();
  }

  @override
  Future<Conversation> createConversation({
    required List<int> participantIds,
    String? name,
  }) async {
    final conv = await remoteDataSource.createConversation(
      participantIds: participantIds,
      name: name,
    );
    await isar.writeTxn(() async {
      await isar.collection<LocalConversation>().put(conv.toLocal());
    });
    return conv;
  }

  @override
  Future<void> markMessagesRead(List<int> messageIds) {
    return remoteDataSource.markMessagesRead(messageIds);
  }

  @override
  Future<Message> sendMessage({
    required int conversationId,
    required int fromUserId,
    required String requestId,
    required String content,
    required DateTime createdAt,
  }) async {
    final tempRemoteId = -DateTime.now().millisecondsSinceEpoch;
    final localMsg = LocalMessage()
      ..remoteId = tempRemoteId
      ..conversationId = conversationId
      ..fromUserId = fromUserId
      ..toUserId = null
      ..content = content
      ..createdAt = createdAt
      ..status = 'sending';

    await isar.writeTxn(() async {
      await isar.collection<LocalMessage>().put(localMsg);
    });

    await updateConversationPreview(
      conversationId: conversationId,
      lastMessage: content,
      lastSyncedAt: createdAt,
    );

    try {
      final msg = await remoteDataSource.sendMessage(
        conversationId: conversationId,
        requestId: requestId,
        content: content,
        createdAt: createdAt,
      );

      await isar.writeTxn(() async {
        final localMessage = await isar
            .collection<LocalMessage>()
            .filter()
            .remoteIdEqualTo(tempRemoteId)
            .findFirst();
        if (localMessage != null) {
          localMessage.remoteId = msg.id;
          localMessage.toUserId = msg.toUserId;
          localMessage.content = msg.content;
          localMessage.status = msg.status;
          await isar.collection<LocalMessage>().put(localMessage);
        } else {
          await isar.collection<LocalMessage>().put(msg.toLocal());
        }
      });

      return msg;
    } catch (e) {
      print('Error in sendMessage: $e');

      await isar.writeTxn(() async {
        localMsg.status = 'failed';
        await isar.collection<LocalMessage>().put(localMsg);
      });
      rethrow;
    }
  }
}
